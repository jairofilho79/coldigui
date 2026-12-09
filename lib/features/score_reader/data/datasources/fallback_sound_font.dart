import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// SoundFont 2 mínimo em memória: um Grand Piano acústico de 3 zonas
/// (graves, médios e agudos, banco 0, programa 0) com decaimento natural.
///
/// É o instrumento sempre disponível — sem download e sem licença de
/// terceiros — para que o play soe musical e encorpado de imediato enquanto o
/// SoundFont completo não chega (ou quando não há rede).
Uint8List buildFallbackSoundFont({int sampleRate = 44100}) {
  const zones = [
    (
      name: 'Piano Bass',
      keyMin: 0,
      keyMax: 53,
      rootKey: 45, // A2 (110 Hz)
      pitchCorrection: 0,
      period: 401,
      cycles: 8,
      harmonics: [1.0, 0.42, 0.18, 0.08, 0.03],
      decaySec: 2.6,
      sustainCb: 380,
      releaseSec: 0.38,
    ),
    (
      name: 'Piano Mid',
      keyMin: 54,
      keyMax: 71,
      rootKey: 60, // C4 (261.63 Hz)
      pitchCorrection: 4,
      period: 169,
      cycles: 20,
      harmonics: [1.0, 0.34, 0.13, 0.04],
      decaySec: 2.1,
      sustainCb: 360,
      releaseSec: 0.32,
    ),
    (
      name: 'Piano Treble',
      keyMin: 72,
      keyMax: 127,
      rootKey: 76, // E5 (659.25 Hz)
      pitchCorrection: 3,
      period: 67,
      cycles: 40,
      harmonics: [1.0, 0.22, 0.06],
      decaySec: 1.6,
      sustainCb: 340,
      releaseSec: 0.26,
    ),
  ];

  Uint8List name(String s, int size) {
    final out = Uint8List(size);
    final bytes = ascii.encode(s);
    out.setRange(0, math.min(bytes.length, size - 1), bytes);
    return out;
  }

  final pcmSamples = <int>[];
  final shdr = BytesBuilder();
  final ibag = BytesBuilder();
  final igen = BytesBuilder();
  var genIndex = 0;

  for (var z = 0; z < zones.length; z++) {
    final zone = zones[z];
    final length = zone.period * zone.cycles;
    final startSample = pcmSamples.length;
    final endSample = startSample + length;
    final norm = zone.harmonics.reduce((a, b) => a + b);

    for (var i = 0; i < length; i++) {
      var v = 0.0;
      for (var h = 0; h < zone.harmonics.length; h++) {
        v +=
            zone.harmonics[h] *
            math.sin(2 * math.pi * (h + 1) * i / zone.period);
      }
      pcmSamples.add((v / norm * 0.72 * 32767).round());
    }
    // 46 amostras zeradas exigidas pela especificação SF2 após cada sample.
    for (var p = 0; p < 46; p++) {
      pcmSamples.add(0);
    }

    shdr
      ..add(name(zone.name, 20))
      ..add(_u32(startSample))
      ..add(_u32(endSample))
      ..add(_u32(startSample))
      ..add(_u32(endSample))
      ..add(_u32(sampleRate))
      ..add([zone.rootKey, zone.pitchCorrection & 0xFF])
      ..add(_u16(0))
      ..add(_u16(1)); // mono

    final zoneGens = <(int, int)>[
      (43, (zone.keyMax << 8) | zone.keyMin), // keyRange (primeiro)
      (34, _timecents(0.004)), // ataque suave sem estalo
      (36, _timecents(zone.decaySec)), // decaimento natural de piano
      (37, zone.sustainCb), // sustentação baixa (-34 a -38 dB)
      (38, _timecents(zone.releaseSec)), // release
      (48, 20), // atenuação 2 dB (headroom para polifonia)
      (54, 1), // loop contínuo
      (53, z), // sampleID (precisa ser o último)
    ];

    ibag
      ..add(_u16(genIndex))
      ..add(_u16(0));
    genIndex += zoneGens.length;
    for (final (op, amount) in zoneGens) {
      igen
        ..add(_u16(op))
        ..add(_u16(amount & 0xFFFF));
    }
  }

  // Terminadores EOI / terminal igen / EOS
  ibag
    ..add(_u16(genIndex))
    ..add(_u16(0));
  igen
    ..add(_u16(0))
    ..add(_u16(0));
  shdr
    ..add(name('EOS', 20))
    ..add(Uint8List(26));

  final pcm = ByteData(pcmSamples.length * 2);
  for (var i = 0; i < pcmSamples.length; i++) {
    pcm.setInt16(i * 2, pcmSamples[i], Endian.little);
  }

  final phdr = BytesBuilder()
    ..add(name('Coldigui Grand', 20))
    ..add(_u16(0)) // preset
    ..add(_u16(0)) // banco
    ..add(_u16(0)) // bag index
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(name('EOP', 20))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(1))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0));
  final pbag = BytesBuilder()
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(1))
    ..add(_u16(0));
  final pmod = Uint8List(10);
  final pgen = BytesBuilder()
    ..add(_u16(41)) // instrumento
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0));
  final inst = BytesBuilder()
    ..add(name('Grand Piano', 20))
    ..add(_u16(0))
    ..add(name('EOI', 20))
    ..add(_u16(zones.length));
  final imod = Uint8List(10);

  final info = _list('INFO', [
    _chunk('ifil', [..._u16(2), ..._u16(1)]),
    _chunk('isng', name('EMU8000', 8)),
    _chunk('INAM', name('Coldigui Grand', 15)),
  ]);
  final sdta = _list('sdta', [_chunk('smpl', pcm.buffer.asUint8List())]);
  final pdta = _list('pdta', [
    _chunk('phdr', phdr.toBytes()),
    _chunk('pbag', pbag.toBytes()),
    _chunk('pmod', pmod),
    _chunk('pgen', pgen.toBytes()),
    _chunk('inst', inst.toBytes()),
    _chunk('ibag', ibag.toBytes()),
    _chunk('imod', imod),
    _chunk('igen', igen.toBytes()),
    _chunk('shdr', shdr.toBytes()),
  ]);
  final body = [...ascii.encode('sfbk'), ...info, ...sdta, ...pdta];
  return Uint8List.fromList(_chunk('RIFF', body));
}

int _timecents(double seconds) => (1200 * math.log(seconds) / math.ln2).round();

List<int> _u16(int v) => [v & 0xFF, (v >> 8) & 0xFF];

List<int> _u32(int v) => [
  v & 0xFF,
  (v >> 8) & 0xFF,
  (v >> 16) & 0xFF,
  (v >> 24) & 0xFF,
];

List<int> _chunk(String id, List<int> data) => [
  ...ascii.encode(id),
  ..._u32(data.length),
  ...data,
  if (data.length.isOdd) 0,
];

List<int> _list(String type, List<List<int>> chunks) =>
    _chunk('LIST', [...ascii.encode(type), for (final c in chunks) ...c]);
