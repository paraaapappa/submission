require 'net/http'
require 'uri'
require 'json'

class PricingApiService
  # Pricing API host configuration:
  # - Development (Docker): Uses host.docker.internal to reach host machine
  #     Note: On Linux, container must be started with --add-host=host.docker.internal:host-gateway
  #           else, the test will make a pizdec. 
  def initialize(host = nil)
    # @counter = 0
    @host = host || ENV.fetch('PRICING_API_HOST', 'http://host.docker.internal:8080')
    @cache = RateCache.new
    @locks = {}
    @locks_mutex = Mutex.new
  end

  # get_rate checks the cache if the value has been fetched before.
  #
  # If it is fetched recently, return the value without fetching.
  # If it is fetched not so recently, fetch the value and update the cache.
  # If it's not been fetched yet, fetch the value and update the cache.
  #
  # It locks the read/write on key level {period}-{hotel}-{room} to prevent multiple heavy API fetching at the same time.
  def get_rate(period:, hotel:, room:)
    cache_key = build_cache_key(period: period, hotel: hotel, room: room)

    cached_rate = get_from_cache(cache_key)
    if cached_rate
      # puts "Cache HIT: #{cache_key}"
      return cached_rate
    end

    lock = get_or_create_lock(cache_key)

    lock.synchronize do
      # Double-checked locking
      #   If another thread got the write lock while this one was waiting for it,
      #   this lock should not fetch the API a second time.
      cached_rate = get_from_cache(cache_key)
      if cached_rate
        # puts "Cache HIT after lock acquisition: #{cache_key}"
        return cached_rate
      end

      # puts "Cache MISS: #{cache_key}, calling API"
      rate = fetch_from_api(period, hotel, room)

      store_in_cache(
        cache_key: cache_key,
        rate: rate,
        ttl: ENV.fetch('PRICING_API_COOLDOWN', '300').to_i,
      )

      return rate
    end
  end

  private

  def build_cache_key(period:, hotel:, room:)
    return "#{period}-#{hotel}-#{room}"
  end

  def get_from_cache(cache_key)
    @cache.get(cache_key)
  end

  def store_in_cache(cache_key:, rate:, ttl:)
    @cache.set(cache_key, rate, ttl: ttl)
  end

  def get_or_create_lock(cache_key)
    @locks_mutex.synchronize do
      if @locks[cache_key].nil?
        @locks[cache_key] = Mutex.new
      end
      @locks[cache_key]
    end
  end

  def fetch_from_api(period, hotel, room)
    # if @counter < 5
    #   @counter += 1
    #   sleep(0.08)
    #   raise StandardError, "Sussy baka, bonk"
    # end

    sleep(0.001) # Add some artificial sleep time to mimic concurrency better.

    uri = URI.parse("#{@host}/pricing")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = 1  # Just in case the request takes too long.
    http.read_timeout = 1  # Just in case the request takes too long.

    request = Net::HTTP::Post.new(uri.request_uri)
    request["Content-Type"] = "application/json"
    request["token"] = "04aa6f42aa03f220c2ae9a276cd68c62"

    request.body = {
      attributes: [
        {
          period: period,
          hotel: hotel,
          room: room,
        }
      ],
    }.to_json

    begin
      response = http.request(request)

      if response.code != "200"
        raise StandardError, "API returned #{response.code}: #{response.body}"
      end

      json_response = JSON.parse(response.body)

      # The API sometimes returns error despite code 200...
      if json_response["status"] == "error"
        raise StandardError, "API error: #{json_response["message"]}"
      end

      # Just in case there's no rates, not happening yet but just in case length = 0.
      rates = json_response["rates"]
      raise StandardError, "No rates returned from API" if rates.nil? || rates.empty?

      # TODO: What does the biz say about this case where the rate is not given back?
      rate = rates[0]["rate"]
      raise StandardError, "Rate data missing from response" if rate.nil?

      # The API sometimes returns string instead of number...
      return rate.to_s

    rescue Net::OpenTimeout, Net::ReadTimeout => e
      raise StandardError, "API request timed out after 3 seconds: #{e.message}"
    rescue JSON::ParserError => e
      raise StandardError, "Invalid JSON response from API: #{e.message}"
    rescue StandardError => e
      raise e
    end
  end
end

# Exception:
# 
# [1]
# Code = 200
# {
# 	"message": "Failed to process rates due to an intermittent issue.",
# 	"status": "error"
# }
# 
# [2]
# Code = 500
# {
# 	"error": "An unexpected internal error occurred"
# }
# 
# [3]
# Rate is not returned at all.
# 
# [4]
# The returned rate is int most of the time, but sometimes string
# 
# [5]
# Request takes along time to execute, and should be retried if not response in 3s.
