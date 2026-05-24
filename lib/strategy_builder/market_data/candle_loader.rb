# frozen_string_literal: true

require "net/http"

module StrategyBuilder
  class CandleLoader
    TIMEFRAME_SECONDS = {
      '1m' => 60, '3m' => 180, '5m' => 300, '15m' => 900,
      '30m' => 1800, '1h' => 3600, '2h' => 7200, '4h' => 14_400,
      '6h' => 21_600, '1d' => 86_400, '1w' => 604_800
    }.freeze

    # CoinDCX candle endpoint resolution mapping
    RESOLUTION_MAP = {
      '1m' => '1', '3m' => '3', '5m' => '5', '15m' => '15',
      '30m' => '30', '1h' => '60', '2h' => '120', '4h' => '240',
      '6h' => '360', '1d' => '1D', '1w' => '1W'
    }.freeze

    MAX_CANDLES_PER_REQUEST = 1000
    # Values above this are treated as milliseconds (CoinDCX) and converted to Unix seconds.
    MAX_UNIX_SECONDS_SANE = 10_000_000_000

    def initialize(client: StrategyBuilder.coindcx_client, market_data_source: nil)
      @client = client
      @logger = StrategyBuilder.logger
      @market_data_source = market_data_source || StrategyBuilder.configuration.market_data_source || "auto"
    end

    # Fetch candles for an instrument across a date range.
    # Returns Array<Hash> with keys: :timestamp, :open, :high, :low, :close, :volume
    def fetch(instrument:, timeframe:, from:, to: Time.now)
      case @market_data_source.to_s.downcase
      when "binance"
        fetch_binance(instrument: instrument, timeframe: timeframe, from: from, to: to)
      when "coindcx"
        fetch_coindcx(instrument: instrument, timeframe: timeframe, from: from, to: to)
      else # "auto"
        begin
          fetch_binance(instrument: instrument, timeframe: timeframe, from: from, to: to)
        rescue StandardError, Timeout::Error => e
          @logger.warn { "Binance candle fetch failed for #{instrument} (#{e.class}: #{e.message}). Falling back to CoinDCX." }
          fetch_coindcx(instrument: instrument, timeframe: timeframe, from: from, to: to)
        end
      end
    end

    # Fetch candles for multiple timeframes in parallel-ready structure
    def fetch_mtf(instrument:, timeframes:, from:, to: Time.now)
      timeframes.each_with_object({}) do |tf, result|
        result[tf] = fetch(instrument: instrument, timeframe: tf, from: from, to: to)
        @logger.info { "Loaded #{result[tf].size} candles for #{instrument} #{tf}" }
      end
    end

    private

    def fetch_coindcx(instrument:, timeframe:, from:, to:)
      resolution = RESOLUTION_MAP.fetch(timeframe) do
        raise DataError, "Unknown timeframe: #{timeframe}"
      end

      from_ts = from.is_a?(Time) ? from.to_i : from
      to_ts = to.is_a?(Time) ? to.to_i : to
      tf_secs = TIMEFRAME_SECONDS.fetch(timeframe)

      all_candles = []
      cursor = from_ts

      loop do
        break if cursor >= to_ts

        window_end = [cursor + (MAX_CANDLES_PER_REQUEST * tf_secs), to_ts].min
        @logger.debug { "Fetching CoinDCX #{instrument} #{timeframe} from #{Time.at(cursor)} to #{Time.at(window_end)}" }

        raw = fetch_batch(
          instrument: instrument,
          resolution: resolution,
          from: cursor,
          to: window_end
        )

        if raw.nil? || raw.empty?
          # Skip gap in data
          cursor = window_end
          next
        end

        normalized = raw.map { |c| normalize_candle(c, timeframe) }
        # CoinDCX returns data descending. Sort ascending to ensure chronological order.
        normalized.sort_by! { |c| c[:timestamp] }
        all_candles.concat(normalized)

        last_ts = normalized.last[:timestamp]

        # Advance cursor safely, skipping to window_end if we fetched fewer candles than expected (data gaps)
        cursor = [last_ts + tf_secs, window_end].max
      end

      deduplicate(all_candles).sort_by { |c| c[:timestamp] }
    end

    def fetch_binance(instrument:, timeframe:, from:, to:)
      binance_symbol = map_to_binance_symbol(instrument)
      from_ts = from.is_a?(Time) ? from.to_i : from
      to_ts = to.is_a?(Time) ? to.to_i : to
      tf_secs = TIMEFRAME_SECONDS.fetch(timeframe)
      tf_ms = tf_secs * 1000

      from_ms = from_ts * 1000
      to_ms = to_ts * 1000

      all_candles = []
      cursor_ms = from_ms

      loop do
        break if cursor_ms >= to_ms

        @logger.debug { "Fetching Binance #{binance_symbol} #{timeframe} from #{Time.at(cursor_ms / 1000)} to #{Time.at(to_ms / 1000)}" }

        raw = fetch_binance_batch(
          symbol: binance_symbol,
          interval: timeframe,
          startTime: cursor_ms,
          endTime: to_ms,
          limit: 1000
        )

        if raw.nil? || raw.empty?
          break
        end

        normalized = raw.map { |c| normalize_binance_candle(c, timeframe) }
        normalized.sort_by! { |c| c[:timestamp] }
        all_candles.concat(normalized)

        last_ts = normalized.last[:timestamp]
        last_ms = last_ts * 1000

        next_cursor_ms = last_ms + tf_ms
        if next_cursor_ms <= cursor_ms
          next_cursor_ms = cursor_ms + tf_ms
        end
        cursor_ms = next_cursor_ms
      end

      deduplicate(all_candles).sort_by { |c| c[:timestamp] }
    end

    def fetch_binance_batch(symbol:, interval:, startTime:, endTime:, limit:)
      uri = URI("https://fapi.binance.com/fapi/v1/klines")
      params = {
        symbol: symbol,
        interval: interval,
        startTime: startTime,
        endTime: endTime,
        limit: limit
      }
      uri.query = URI.encode_www_form(params)

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, read_timeout: 15, open_timeout: 15) do |http|
        req = Net::HTTP::Get.new(uri)
        req["Accept"] = "application/json"
        req["User-Agent"] = "strategy-builder/1.0"
        http.request(req)
      end

      if response.code.to_i == 200
        JSON.parse(response.body)
      else
        raise DataError, "Binance API returned HTTP #{response.code}: #{response.body}"
      end
    end

    def map_to_binance_symbol(instrument)
      symbol = instrument.to_s.upcase
      symbol = symbol[2..-1] if symbol.start_with?("B-")
      symbol.gsub("_", "")
    end

    def normalize_binance_candle(raw, timeframe)
      {
        timestamp: (raw[0] / 1000).to_i,
        open: raw[1].to_f,
        high: raw[2].to_f,
        low: raw[3].to_f,
        close: raw[4].to_f,
        volume: raw[5].to_f,
        timeframe: timeframe
      }
    end

    def fetch_batch(instrument:, resolution:, from:, to:)
      # CoinDCX futures: coindcx-client exposes GET /market_data/candlesticks via
      # CoinDCX::REST::Futures::MarketData#list_candlesticks (not #candles).
      raw = @client.futures.market_data.list_candlesticks(
        pair: instrument,
        from: from,
        to: to,
        resolution: resolution
      )
      coerce_candlestick_rows(raw)
    rescue CoinDCX::Errors::RateLimitError => e
      @logger.warn { "Rate limited, backing off: #{e.message}" }
      sleep(e.respond_to?(:retry_after) ? e.retry_after : 2)
      retry
    rescue CoinDCX::Errors::TransportError => e
      @logger.error { "Transport error fetching candles: #{e.message}" }
      nil
    end

    def coerce_candlestick_rows(raw)
      case raw
      when Array then raw
      when Hash
        raw['data'] || raw[:data] ||
          raw['candles'] || raw[:candles] ||
          raw['candlesticks'] || raw[:candlesticks] || []
      else
        []
      end
    end

    def normalize_candle(raw, timeframe)
      {
        timestamp: normalize_candle_timestamp(raw['time'] || raw['t'] || raw[:time] || raw[:t]),
        open: (raw['open'] || raw['o'] || raw[:open] || raw[:o]).to_f,
        high: (raw['high'] || raw['h'] || raw[:high] || raw[:h]).to_f,
        low: (raw['low'] || raw['l'] || raw[:low] || raw[:l]).to_f,
        close: (raw['close'] || raw['c'] || raw[:close] || raw[:c]).to_f,
        volume: (raw['volume'] || raw['v'] || raw[:volume] || raw[:v]).to_f,
        timeframe: timeframe
      }
    end

    def normalize_candle_timestamp(value)
      return value.to_i if value.is_a?(Time)

      i = Integer(value)
      # Collapse ms (or rarer sub-second encodings) into seconds for Time.at / session day keys.
      3.times do
        break if i <= MAX_UNIX_SECONDS_SANE

        i /= 1000
      end
      i
    rescue ArgumentError, TypeError
      raise DataError, "Invalid candle timestamp: #{value.inspect}"
    end

    def deduplicate(candles)
      candles.uniq { |c| c[:timestamp] }
    end
  end
end
