#!/bin/bash
clear

# 1. Dynamic Greeting
HOUR=$(date +%H)
if [ "$HOUR" -lt 12 ]; then
    GREETING="Good Morning"
elif [ "$HOUR" -lt 18 ]; then
    GREETING="Good Afternoon"
else
    GREETING="Good Evening"
fi

figlet "$GREETING" | lolcat

# 2. Local Weather with Caching, Conditions & Daily High/Low
echo "--- Local Weather ---"
CACHE_FILE="/tmp/shippensburg_weather.txt"

if [ ! -f "$CACHE_FILE" ] || [ -n "$(find "$CACHE_FILE" -mmin +30 2>/dev/null)" ]; then
    python3 - << 'EOF' > "$CACHE_FILE" 2>/dev/null
import urllib.request, urllib.parse, json

codes = {
    0: "Clear Sky", 1: "Mainly Clear", 2: "Partly Cloudy", 3: "Overcast",
    45: "Foggy", 48: "Depositing Rime Fog",
    51: "Light Drizzle", 53: "Moderate Drizzle", 55: "Dense Drizzle",
    61: "Slight Rain", 63: "Moderate Rain", 65: "Heavy Rain",
    71: "Light Snow", 73: "Moderate Snow", 75: "Heavy Snow", 77: "Snow Grains",
    80: "Rain Showers", 81: "Moderate Showers", 82: "Violent Showers",
    85: "Snow Showers", 86: "Heavy Snow Showers",
    95: "Thunderstorm", 96: "Thunderstorm w/ Hail", 99: "Severe Thunderstorm"
}

host = "api." + "open-meteo.com"
path = "/v1/" + "forecast"
params = urllib.parse.urlencode({
    "latitude": 40.05,
    "longitude": -77.52,
    "current": "temperature_2m,wind_speed_10m,weather_code",
    "daily": "temperature_2m_max,temperature_2m_min",
    "temperature_unit": "fahrenheit",
    "wind_speed_unit": "mph",
    "timezone": "America/New_York",
    "forecast_days": 1
})
url = "https://" + host + path + "?" + params

res = json.loads(urllib.request.urlopen(url, timeout=4).read())
curr = res["current"]
daily = res["daily"]

desc = codes.get(curr["weather_code"], "Unknown")
high = daily["temperature_2m_max"][0]
low = daily["temperature_2m_min"][0]

print(f"Shippensburg: {curr['temperature_2m']}°F ({desc}) | Wind {curr['wind_speed_10m']} mph")
print(f"Today's High: {high}°F | Low: {low}°F")
EOF
fi

if [ -s "$CACHE_FILE" ]; then
    cat "$CACHE_FILE"
else
    echo "Weather unavailable (offline)"
fi

# 3. System Health
echo -e "\n--- System Health ---"
uptime -p
df -h / | awk 'NR==2 {print "Disk Used: " $3 " / " $2 " (" $5 ")"}'

# 4. Network Security Alerts
echo -e "\n\033[1;31m--- Network Security Alerts ---\033[0m"
if [ -s ~/new_devices.log ]; then
    tail -n 3 ~/new_devices.log
    echo -e "\033[1;33m(Tip: Run 'clearalerts' to dismiss these alerts)\033[0m"
else
    echo -e "\033[1;32mNo new devices detected on Wi-Fi.\033[0m"
fi
