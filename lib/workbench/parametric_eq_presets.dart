class ParametricEqBand {
  final double freqHz;
  final double gainDb;
  final double q;
  final bool bypass;

  const ParametricEqBand(this.freqHz, this.gainDb, this.q, this.bypass);
}

class ParametricEqPreset {
  final String id;
  final String name;
  final String category;
  final List<ParametricEqBand> bands;

  const ParametricEqPreset(this.id, this.name, this.category, this.bands);
}

const List<ParametricEqPreset> parametricEqPresets = [
  ParametricEqPreset('general_flat', 'Flat Curve', 'General', [
    ParametricEqBand(60, 0, 0.7, false),
    ParametricEqBand(120, 0, 0.7, false),
    ParametricEqBand(250, 0, 0.7, false),
    ParametricEqBand(500, 0, 0.7, false),
    ParametricEqBand(1000, 0, 0.7, false),
    ParametricEqBand(2000, 0, 0.7, false),
    ParametricEqBand(4000, 0, 0.7, false),
    ParametricEqBand(8000, 0, 0.7, false),
  ]),
  ParametricEqPreset('general_warm_bass', 'Warm Bass', 'General', [
    ParametricEqBand(60, 4.5, 0.9, false),
    ParametricEqBand(120, 3, 1.0, false),
    ParametricEqBand(250, 1, 1.0, false),
    ParametricEqBand(500, -1, 1.2, false),
    ParametricEqBand(2000, -0.5, 1.0, false),
    ParametricEqBand(8000, 1.5, 0.7, false),
  ]),
  ParametricEqPreset('general_bright_air', 'Bright Air', 'General', [
    ParametricEqBand(120, -1.5, 0.8, false),
    ParametricEqBand(350, -0.5, 1.0, false),
    ParametricEqBand(2000, 1.5, 1.0, false),
    ParametricEqBand(4000, 2.5, 1.1, false),
    ParametricEqBand(8000, 3, 0.8, false),
    ParametricEqBand(12000, 2, 0.7, false),
  ]),
  ParametricEqPreset('general_late_night', 'Late Night', 'General', [
    ParametricEqBand(60, 2, 0.8, false),
    ParametricEqBand(120, 1, 1.0, false),
    ParametricEqBand(500, -1.5, 1.2, false),
    ParametricEqBand(2500, -2.5, 1.0, false),
    ParametricEqBand(6000, -3, 1.0, false),
    ParametricEqBand(12000, -2, 0.7, false),
  ]),
  ParametricEqPreset('general_smile_curve', 'Smile Curve', 'General', [
    ParametricEqBand(50, 3, 0.9, false),
    ParametricEqBand(150, 1.5, 1.0, false),
    ParametricEqBand(800, -2, 1.1, false),
    ParametricEqBand(2500, -1.5, 1.0, false),
    ParametricEqBand(6000, 2, 0.9, false),
    ParametricEqBand(12000, 3, 0.7, false),
  ]),
  ParametricEqPreset('headphones_vocal_clarity', 'Vocal Clarity', 'Headphones', [
    ParametricEqBand(80, -2, 0.9, false),
    ParametricEqBand(250, -1, 1.0, false),
    ParametricEqBand(800, 1.5, 1.2, false),
    ParametricEqBand(1800, 3, 1.1, false),
    ParametricEqBand(3500, 2, 1.0, false),
    ParametricEqBand(9000, 1, 0.8, false),
  ]),
  ParametricEqPreset('headphones_de_harsh', 'De-Harsh', 'Headphones', [
    ParametricEqBand(120, -1, 0.8, false),
    ParametricEqBand(2000, -1.5, 1.4, false),
    ParametricEqBand(3200, -3.5, 1.6, false),
    ParametricEqBand(4500, -2.5, 1.4, false),
    ParametricEqBand(8000, 1, 0.9, false),
  ]),
  ParametricEqPreset('headphones_sub_punch', 'Sub Punch', 'Headphones', [
    ParametricEqBand(40, 4, 0.9, false),
    ParametricEqBand(70, 3, 1.0, false),
    ParametricEqBand(140, -1, 1.2, false),
    ParametricEqBand(300, -2, 1.0, false),
    ParametricEqBand(2500, 1, 1.0, false),
    ParametricEqBand(10000, 1.5, 0.8, false),
  ]),
  ParametricEqPreset('speakers_small_speaker', 'Small Speaker', 'Speakers', [
    ParametricEqBand(100, -3, 0.9, false),
    ParametricEqBand(200, -1.5, 1.0, false),
    ParametricEqBand(700, 1, 1.1, false),
    ParametricEqBand(1500, 2, 1.0, false),
    ParametricEqBand(3500, 2.5, 1.0, false),
    ParametricEqBand(8000, 1, 0.8, false),
  ]),
  ParametricEqPreset('speakers_car_cabin', 'Car Cabin', 'Speakers', [
    ParametricEqBand(80, 2, 0.9, false),
    ParametricEqBand(180, -2, 1.1, false),
    ParametricEqBand(500, -1, 1.0, false),
    ParametricEqBand(1200, 2.5, 1.0, false),
    ParametricEqBand(3000, 3, 1.1, false),
    ParametricEqBand(9000, 2, 0.8, false),
  ]),
  ParametricEqPreset('voice_podcast_clarity', 'Podcast Clarity', 'Voice/Podcast', [
    ParametricEqBand(80, -3, 0.8, false),
    ParametricEqBand(180, -1.5, 1.0, false),
    ParametricEqBand(500, 1, 1.1, false),
    ParametricEqBand(1500, 3, 1.0, false),
    ParametricEqBand(3500, 4, 1.1, false),
    ParametricEqBand(7000, 1.5, 0.8, false),
  ]),
  ParametricEqPreset('voice_radio_presence', 'Radio Presence', 'Voice/Podcast', [
    ParametricEqBand(100, -4, 0.8, false),
    ParametricEqBand(250, -2, 1.0, false),
    ParametricEqBand(1000, 2, 1.1, false),
    ParametricEqBand(2500, 4.5, 1.2, false),
    ParametricEqBand(4500, 3, 1.0, false),
    ParametricEqBand(9000, -1, 0.8, false),
  ]),
];

const List<String> parametricEqCategories = [
  'General',
  'Headphones',
  'Speakers',
  'Voice/Podcast',
];

double recommendedPreampDb(ParametricEqPreset preset) {
  var maxBoost = 0.0;
  for (final b in preset.bands) {
    if (!b.bypass && b.gainDb > maxBoost) maxBoost = b.gainDb;
  }
  return -maxBoost;
}

List<String> buildParametricEqFilters(ParametricEqPreset preset, {int? sampleRateHz}) {
  final nyquist = sampleRateHz == null ? null : sampleRateHz / 2.0;
  return preset.bands
      .where((b) => !b.bypass && b.gainDb.abs() >= 0.05)
      .map((b) {
        var f = b.freqHz;
        if (nyquist != null && f >= nyquist) f = nyquist - 100;
        return 'equalizer=f=${f.toStringAsFixed(0)}:t=q:w=${b.q.toStringAsFixed(2)}:g=${b.gainDb.toStringAsFixed(1)}';
      })
      .toList();
}

List<ParametricEqPreset> searchParametricEqPresets(String query, {String? category}) {
  final q = query.trim().toLowerCase();
  return parametricEqPresets.where((p) {
    if (category != null && p.category != category) return false;
    return q.isEmpty ||
        p.name.toLowerCase().contains(q) ||
        p.id.toLowerCase().contains(q);
  }).toList();
}

ParametricEqPreset? findParametricEqPreset(String id) {
  for (final p in parametricEqPresets) {
    if (p.id == id) return p;
  }
  return null;
}
