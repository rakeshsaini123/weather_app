class WeatherController < ApplicationController
  require 'httparty'


  def index
  end

  def fetch
    address = params[:address]

    # Use Geocoder to get lat/lng and zip code
    location = Geocoder.search(address).first

    if location
      zip = location.postal_code
      lat = location.latitude
      lon = location.longitude

      cache_key = "weather_#{zip}"
      cached_data = Rails.cache.read(cache_key)

      if cached_data
        @weather = cached_data
        @from_cache = true
      else
        @weather = fetch_weather_data(lat, lon)
        Rails.cache.write(cache_key, @weather, expires_in: 30.minutes)
        @from_cache = false
      end

      render :show
    else
      flash[:error] = "Could not find address."
      redirect_to root_path
    end
  end

  private

  def fetch_weather_data(lat, lon)
    api_key = ENV['WEATHER_API_KEY'] # Use OpenWeatherMap or similar
    url = "https://api.openweathermap.org/data/2.5/weather?lat=#{lat}&lon=#{lon}&units=imperial&appid=#{api_key}"
    response = HTTParty.get(url)
    data = JSON.parse(response.body)
    tem = (data['main']['temp'] - 32) * 5/9
    high = (data['main']['temp_max'] - 32) * 5/9
    low = (data['main']['temp_min'] - 32) * 5/9
    {
      temperature: tem&.round(2),
      high: high&.round(2),
      low: low&.round(2),
      description: data['weather'][0]['description']
    }
  end

end
