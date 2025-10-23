WeatherApp::Application.routes.draw do
  root to: 'weather#index'
  post 'weather/fetch'
end
