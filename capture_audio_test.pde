import ddf.minim.*;

Minim minim;
AudioInput in;

int bufferSize = 2048; // buffer plus grand = meilleure résolution en basses fréquences

String[] noteNames = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"};

// --- Plages calibrées mesurées sur votre setup ---
float VOL_MIN = 0,    VOL_MAX = 1000;
float FREQ_MIN = 0,   FREQ_MAX = 1200;

// --- Feuille A5 en cm (changez l'ordre si vous voulez l'orienter paysage) ---
float PAPER_WIDTH_CM  = 14.8;
float PAPER_HEIGHT_CM = 21.0;

void setup() {
  size(500, 200);
  minim = new Minim(this);
  in = minim.getLineIn(Minim.MONO, bufferSize);
}

void draw() {
  background(0);

  float volume = in.mix.level() * 1000; // remis à l'échelle 0-1000 mesurée
  float freq = getPitchAutocorrelation(in.mix, in.sampleRate());
  String noteName = freqToNoteName(freq);

  // --- Conversion volume/fréquence -> coordonnées sur la feuille (en cm) ---
  float x = map(constrain(freq, FREQ_MIN, FREQ_MAX), FREQ_MIN, FREQ_MAX, 0, PAPER_WIDTH_CM);
  float y = map(constrain(volume, VOL_MIN, VOL_MAX), VOL_MIN, VOL_MAX, 0, PAPER_HEIGHT_CM);

  fill(255);
  textSize(18);
  text("Volume: " + nf(volume, 1, 1), 20, 40);
  text("Frequence: " + nf(freq, 4, 1) + " Hz (" + noteName + ")", 20, 70);
  text("Point sur la feuille -> X: " + nf(x, 1, 1) + " cm   Y: " + nf(y, 1, 1) + " cm", 20, 100);
}

// --- Détection de fréquence par autocorrélation (bien plus précis que la FFT pour une voix seule) ---
float getPitchAutocorrelation(AudioBuffer buffer, float sampleRate) {
  int size = buffer.size();
  float[] samples = new float[size];
  for (int i = 0; i < size; i++) samples[i] = buffer.get(i);

  int minLag = int(sampleRate / 1000.0); // limite haute ~1000 Hz
  int maxLag = int(sampleRate / 70.0);   // limite basse ~70 Hz

  float bestCorrelation = -1;
  int bestLag = -1;

  for (int lag = minLag; lag < maxLag && lag < size; lag++) {
    float sum = 0;
    for (int i = 0; i < size - lag; i++) {
      sum += samples[i] * samples[i + lag];
    }
    if (sum > bestCorrelation) {
      bestCorrelation = sum;
      bestLag = lag;
    }
  }

  if (bestLag <= 0) return 0;
  return sampleRate / bestLag;
}

// --- Convertit une fréquence en nom de note la plus proche (pour vérifier la précision au demi-ton) ---
String freqToNoteName(float freq) {
  if (freq <= 0) return "-";
  float midiNote = 69 + 12 * (log(freq / 440.0) / log(2));
  int rounded = round(midiNote);
  int noteIndex = ((rounded % 12) + 12) % 12;
  int octave = (rounded / 12) - 1;
  return noteNames[noteIndex] + octave;
}

void stop() {
  in.close();
  minim.stop();
  super.stop();
}
