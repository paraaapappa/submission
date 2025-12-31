# RateCache provides a simple mechanism for in-memory caching of pricing rates with TTL (Time To Live).
# Thread-safe implementation using Mutex to prevent race conditions.
class RateCache
  def initialize
    @cache = {}  # Hash<String, CacheEntry>
    @mutex = Mutex.new
  end

  # Retrieve a value from cache if it exists and hasn't expired.
  # Returns nil if cache miss or expired.
  def get(key)
    @mutex.synchronize do
      entry = @cache[key]
      if entry == nil
        return nil
      end

      if entry.is_expired()
        @cache.delete(key)
        return nil
      end

      return entry.value
    end
  end

  # Store a value in cache with a TTL (time to live in seconds).
  # The value will expire after TTL seconds from now.
  def set(key, value, ttl:)
    @mutex.synchronize do
      @cache[key] = CacheEntry.new(value: value, expired_at: Time.now + ttl)
    end
  end
end

# CacheEntry represents a single cached item with its value and expiration time.
# Used internally by RateCache to track when cached values should expire.
class CacheEntry
  attr_accessor :value, :expired_at

  def initialize(value:, expired_at:)
    @value = value
    @expired_at = expired_at
  end

  def is_expired()
    return Time.now > expired_at
  end
end
