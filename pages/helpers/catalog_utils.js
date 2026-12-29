// GraalJS-compatible catalog & currency helpers (no const/let/async/fetch)
output.catalog_utils = {
  parseRp: function (str) {
    if (!str) return 0;
    var digits = String(str).replace(/[^0-9]/g, "");
    return digits ? parseInt(digits, 10) : 0;
  },
  formatRp: function (num) {
    var n = Math.round(Number(num) || 0);
    var s = String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ".");
    return "Rp" + s;
  },
  formatRpRegex: function (num) {
    var n = Math.round(Number(num) || 0);
    var s = String(n).replace(/\B(?=(\d{3})+(?!\d))/g, "\\.");
    return ".*Rp" + s + ".*";
  },
  escapeRegex: function (str) {
    if (!str) return "";
    return String(str).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  },
  extractProductName: function (rawCardText) {
    if (!rawCardText) return "";
    var lines = String(rawCardText).split(/\r?\n/).map(function (l) {
      return l.trim();
    }).filter(function (l) {
      return l.length > 0;
    });
    // Typical card format: ["BO", "beras oye", "Rp20.000", "1 Varian"] or ["BO", "beras oye", "1 Varian"]
    if (lines.length >= 2) {
      // Skip 2-char monogram initial line if present
      if (lines[0].length <= 2 && lines[0] === lines[0].toUpperCase()) {
        return lines[1];
      }
      return lines[0];
    }
    return lines[0] || "";
  }
};
