// GraalJS-compatible dynamic date helpers (no const/let/async/fetch)
(function () {
  var MONTHS_SHORT_ID = [
    "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
    "Jul", "Agu", "Sep", "Okt", "Nov", "Des"
  ];
  var now = new Date();
  var year = now.getFullYear();
  var monthIdx = now.getMonth();
  var prevMonthDate = new Date(year, monthIdx - 1, 1);

  output.date_utils = {
    currentYear: String(year),
    previousYear: String(year - 1),
    currentMonthShort: MONTHS_SHORT_ID[monthIdx],
    currentMonthYearShort: MONTHS_SHORT_ID[monthIdx] + " " + year,
    previousMonthYearShort: MONTHS_SHORT_ID[prevMonthDate.getMonth()] + " " + prevMonthDate.getFullYear()
  };
})();
