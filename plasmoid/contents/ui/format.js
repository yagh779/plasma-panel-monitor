.pragma library

// Formatting helpers shared by the compact and full representations.
// Rates are expressed in bytes per second and converted with a 1024 base.

var RATE_UNITS = ["B/s", "KB/s", "MB/s", "GB/s", "TB/s"];
var SIZE_UNITS = ["B", "KB", "MB", "GB", "TB"];

function normalizeDecimals(decimals) {
    var d = Number(decimals);
    if (!isFinite(d) || d < 0) {
        return 1;
    }
    return Math.floor(d);
}

// Pick a magnitude index for the given value with a fixed unit, or auto.
function autoIndex(value) {
    var index = 0;
    var scaled = value;
    while (scaled >= 1024 && index < RATE_UNITS.length - 1) {
        scaled = scaled / 1024;
        index += 1;
    }
    return index;
}

// Format a bytes-per-second value into a human readable rate string.
// unit: "auto" | "kb" | "mb"; decimals: number of fractional digits.
function formatRate(bytesPerSec, unit, decimals) {
    var value = Number(bytesPerSec);
    if (!isFinite(value) || value < 0) {
        return "--";
    }
    var dec = normalizeDecimals(decimals);
    var index;
    var scaled;
    if (unit === "kb") {
        index = 1;
        scaled = value / 1024;
    } else if (unit === "mb") {
        index = 2;
        scaled = value / (1024 * 1024);
    } else {
        index = autoIndex(value);
        scaled = value / Math.pow(1024, index);
    }
    // Byte magnitudes read better without fractional digits.
    var digits = (index === 0) ? 0 : dec;
    return scaled.toFixed(digits) + " " + RATE_UNITS[index];
}

// Format a byte total (no per-second suffix) into a human readable string.
function formatBytes(bytes, decimals) {
    var value = Number(bytes);
    if (!isFinite(value) || value < 0) {
        return "--";
    }
    var dec = normalizeDecimals(decimals);
    var index = 0;
    var scaled = value;
    while (scaled >= 1024 && index < SIZE_UNITS.length - 1) {
        scaled = scaled / 1024;
        index += 1;
    }
    var digits = (index === 0) ? 0 : dec;
    return scaled.toFixed(digits) + " " + SIZE_UNITS[index];
}
