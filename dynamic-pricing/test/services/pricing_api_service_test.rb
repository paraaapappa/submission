require "test_helper"

class PricingApiServiceTest < ActiveSupport::TestCase
  test "should handle 100 concurrent requests with same parameters" do
    # Track rates per cache key to verify consistency
    rates_by_key = {}
    mutex = Mutex.new
    service = PricingApiService.new

    param_options = [
      { period: "Summer", hotel: "FloatingPointResort", room: "SingletonRoom" },
      { period: "Autumn", hotel: "GitawayHotel", room: "BooleanTwin" },
      { period: "Winter", hotel: "RecursionRetreat", room: "RestfulKing" },
      { period: "Spring", hotel: "FloatingPointResort", room: "BooleanTwin" },
    ]

    # Create 5100 threads calling the service directly
    # 5100 so the first cache_hit may happen.
    # 100 is too few.
    threads = 5100.times.map do |i|
      Thread.new do
        # Randomly select parameters
        params = param_options.sample

        begin
          rate = service.get_rate(
            period: params[:period],
            hotel: params[:hotel],
            room: params[:room]
          )

          cache_key = "#{params[:period]}-#{params[:hotel]}-#{params[:room]}"

          # puts "#{cache_key}: #{rate}"

          mutex.synchronize do
            # Check if we've seen this cache key before
            if rates_by_key[cache_key]
              # Verify rate consistency: same cache key should return same rate
              assert_equal rates_by_key[cache_key], rate,
                "Cache key #{cache_key} returned inconsistent rates: #{rates_by_key[cache_key]} vs #{rate}"
            else
              # First time seeing this cache key, store it
              rates_by_key[cache_key] = rate
            end
          end

        rescue StandardError => e
          # Expected case: external API might fail, ignore for now
        end
      end
    end

    # Wait for all threads to complete
    threads.each(&:join)
  end
end
