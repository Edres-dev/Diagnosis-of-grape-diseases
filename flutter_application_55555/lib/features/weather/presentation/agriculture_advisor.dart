class AgricultureAdvisor {
  static String getIrrigationAdvice({
    required double temp,
    required int humidity,
    required double windSpeed,
    required double rainProbability,
  }) {
    if (rainProbability > 50) {
      return "🌧 لا ترش اليوم - متوقع مطر";
    }
    if (temp > 25) {
      return "🔥 حرارة عالية - اسقِ في المساء";
    }
    if (windSpeed > 25) {
      return "🌬 رياح قوية - تجنب الرش";
    }
    if (humidity < 30) {
      return "💧 رطوبة منخفضة - يفضل الري";
    }
    return "🟢 الظروف مناسبة للري";
  }

  
}
