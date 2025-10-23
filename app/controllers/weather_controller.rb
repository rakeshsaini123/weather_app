class WeatherController < ApplicationController
  require 'httparty'

  def index
    # render form for user to enter address
  end

  def fetch
    address = params[:address]

    if address.blank?
      flash[:error] = "Address can't be blank."
      redirect_to root_path and return
    end

    location = Geocoder.search(address).first

    unless location
      flash[:error] = "Could not find the address."
      redirect_to root_path and return
    end

    lat = location.latitude
    lon = location.longitude
    zip = location.postal_code.presence || "#{lat}_#{lon}"

    cache_key = "weather_#{zip}"
    cached_data = Rails.cache.read(cache_key)

    if cached_data
      @weather = cached_data
      @from_cache = true
      render :show and return
    end

    weather_data = fetch_weather_data(lat, lon)

    if weather_data.is_a?(Hash)
      Rails.cache.write(cache_key, weather_data, expires_in: 30.minutes)
      @weather = weather_data
      @from_cache = false
      render :show
    else
      # error string returned
      flash[:error] = weather_data
      redirect_to root_path
    end
  end

  private

  def fetch_weather_data(lat, lon)
    api_key = ENV['WEATHER_API_KEY']

    return "Weather API key not configured." unless api_key.present?

    url = "https://api.openweathermap.org/data/2.5/weather?lat=#{lat}&lon=#{lon}&units=imperial&appid=#{api_key}"

    begin
      response = HTTParty.get(url)
    rescue StandardError => e
      Rails.logger.error("Weather API request failed: #{e.message}")
      return "Failed to connect to the weather service: #{e.message}"
    end

    unless response.success?
      Rails.logger.error("Weather API returned status #{response.code}: #{response.body}")
      return "Weather service returned error #{response.code}: #{response.message || response.body}"
    end

    data = JSON.parse(response.body) rescue nil

    if data.nil? || data['main'].blank? || data['weather'].blank?
      Rails.logger.error("Invalid weather data received: #{response.body}")
      return "Received invalid data from weather service."
    end

    begin
      tem = (data['main']['temp'] - 32) * 5.0 / 9.0
      high = (data['main']['temp_max'] - 32) * 5.0 / 9.0
      low = (data['main']['temp_min'] - 32) * 5.0 / 9.0

      {
        temperature: tem.round(2),
        high: high.round(2),
        low: low.round(2),
        description: data['weather'][0]['description']
      }
    rescue StandardError => e
      Rails.logger.error("Error processing weather data: #{e.message}")
      return "Failed to process weather data: #{e.message}"
    end
  end
end
