String italianWeekday(int weekday) {
  const List<String> it = [
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
    'Domenica',
  ];
  return it[(weekday - 1).clamp(0, 6)];
}

String italianMonth(int month) {
  const List<String> it = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];
  return it[(month - 1).clamp(0, 11)];
}

String italianDayLabel(DateTime date) {
  return '${italianWeekday(date.weekday)} ${date.day} ${italianMonth(date.month)}';
}
