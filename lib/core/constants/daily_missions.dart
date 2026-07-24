/// One reflection question per weekday for the "Descubrir" daily mission.
/// Indexed like [StreakCalendar]'s week row: Sunday=0 .. Saturday=6
/// (`DateTime.now().weekday % 7`), so both stay in sync.
const List<String> kDailyMissionQuestions = [
  '¿Por qué le darías gracias a Dios hoy?', // Domingo
  '¿Qué carga quieres dejar en manos de Dios esta semana?', // Lunes
  '¿En qué área de tu vida necesitas más fe hoy?', // Martes
  '¿A quién puedes bendecir con tus palabras hoy?', // Miércoles
  '¿Qué promesa de Dios necesitas recordar hoy?', // Jueves
  '¿Qué te trajo paz esta semana?', // Viernes
  '¿Cómo sientes que Dios te ha acompañado esta semana?', // Sábado
];

String dailyMissionQuestionFor(DateTime date) => kDailyMissionQuestions[date.weekday % 7];

/// A second, shorter prompt bank for the optional bonus mission (unlocked
/// by watching a rewarded ad after the main mission is done) — deliberately
/// separate from [kDailyMissionQuestions] so it never repeats that day's
/// main question.
const List<String> kBonusMissionQuestions = [
  '¿Qué pequeño gesto de fe puedes tener hoy?',
  '¿Por quién puedes orar además de por ti mismo hoy?',
  '¿Qué verso o palabra te gustaría recordar el resto del día?',
];

String bonusMissionQuestionFor(DateTime date) => kBonusMissionQuestions[date.day % kBonusMissionQuestions.length];
