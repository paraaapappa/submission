class PricingController < ApplicationController
  VALID_PERIODS = %w[Summer Autumn Winter Spring].freeze
  VALID_HOTELS = %w[FloatingPointResort GitawayHotel RecursionRetreat].freeze
  VALID_ROOMS = %w[SingletonRoom BooleanTwin RestfulKing].freeze

  before_action :validate_params

  # RoR way of singleton...
  def self.pricing_service
    @pricing_service ||= PricingApiService.new
  end

  # In case need to inject mock for testing later.
  def self.pricing_service=(service)
    @pricing_service = service
  end


  def index
    period = params[:period]
    hotel  = params[:hotel]
    room   = params[:room]

    begin
      rate = self.class.pricing_service.get_rate(period: period, hotel: hotel, room: room)

      # puts "Successfully fetched rate for #{period}-#{hotel}-#{room}: #{rate}"
      render json: { rate: rate.to_s }

    rescue StandardError => e
      puts "Failed to fetch pricing for #{period}-#{hotel}-#{room}: #{e.message}"

      render json: {
        error: "Unable to fetch pricing.",
        details: e.message
      }, status: :service_unavailable
    end
  end

  private

  def validate_params
    # Validate required parameters
    unless params[:period].present? && params[:hotel].present? && params[:room].present?
      return render json: { error: "Missing required parameters: period, hotel, room" }, status: :bad_request
    end

    # Validate parameter values
    unless VALID_PERIODS.include?(params[:period])
      return render json: { error: "Invalid period. Must be one of: #{VALID_PERIODS.join(', ')}" }, status: :bad_request
    end

    unless VALID_HOTELS.include?(params[:hotel])
      return render json: { error: "Invalid hotel. Must be one of: #{VALID_HOTELS.join(', ')}" }, status: :bad_request
    end

    unless VALID_ROOMS.include?(params[:room])
      return render json: { error: "Invalid room. Must be one of: #{VALID_ROOMS.join(', ')}" }, status: :bad_request
    end
  end
end
