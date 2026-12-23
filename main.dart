import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const black = Color(0xFF07080C);
const panel = Color(0xF0101B2E);
const rim = Color(0xFF3E6A96);
const gold = Color(0xFFFFC94A);
const ice = Color(0xFF8FE9FF);
const pale = Color(0xFFE8EEF2);
const ground = 320.0;
final rng = math.Random();

double rand(double a, double b) => a + rng.nextDouble() * (b - a);
double mix(double a, double b, double t) => a + (b - a) * t;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: App()));
}

// ---------------------------------------------------------------- data

class Skill {
  const Skill(this.name, this.kind, this.cool, this.power, this.icon);
  final String name, kind;
  final double cool, power;
  final IconData icon;
}

class Hero_ {
  const Hero_(this.name, this.title, this.weapon, this.accent, this.hp, this.atk, this.speed, this.price, this.sound, this.skills);
  final String name, title, weapon, sound;
  final Color accent;
  final double hp, atk, speed;
  final int price;
  final List<Skill> skills;
}

const heroes = [
  Hero_('KAEL', 'Storm Blade', 'sword', Color(0xFF35F0D0), 520, 34, 150, 0, 'thunder', [
    Skill('Thunder Fall', 'strike', 7, 3.2, Icons.bolt),
    Skill('Rift Slash', 'wave', 4, 2.2, Icons.waves),
    Skill('Cyclone', 'spin', 6, 2.0, Icons.cyclone),
    Skill('Flash Step', 'rush', 3, 1.8, Icons.double_arrow),
  ]),
  Hero_('RIVANNE', 'Dusk Reaper', 'scythe', Color(0xFFFF4FA8), 470, 40, 160, 2500, 'void', [
    Skill('Crescent Moon', 'spin', 6, 2.6, Icons.nightlight),
    Skill('Petal Lance', 'wave', 4, 2.4, Icons.filter_vintage),
    Skill('Abyss Ring', 'strike', 8, 3.4, Icons.blur_circular),
    Skill('Phantom Dive', 'rush', 3, 2.0, Icons.double_arrow),
  ]),
  Hero_('NYRA', 'Green Hunter', 'bow', Color(0xFF8CFF66), 430, 30, 165, 4000, 'arrow', [
    Skill('Piercing Light', 'wave', 3, 2.8, Icons.arrow_forward),
    Skill('Arrow Rain', 'strike', 7, 2.8, Icons.water_drop),
    Skill('Volley', 'volley', 5, 1.4, Icons.menu),
    Skill('Back Vault', 'rush', 3, 1.4, Icons.double_arrow),
  ]),
  Hero_('TORVAN', 'Ember Lancer', 'spear', Color(0xFFFF8A2A), 640, 38, 135, 6500, 'fire', [
    Skill('Meteor', 'strike', 8, 3.8, Icons.local_fire_department),
    Skill('Flame Arc', 'spin', 5, 2.3, Icons.whatshot),
    Skill('Dragon Line', 'wave', 5, 2.6, Icons.trending_flat),
    Skill('War Charge', 'rush', 4, 2.4, Icons.double_arrow),
  ]),
  Hero_('VESH', 'Void Claw', 'claws', Color(0xFF9D7BFF), 500, 44, 180, 9000, 'void', [
    Skill('Black Sun', 'strike', 9, 4.2, Icons.brightness_2),
    Skill('Rend', 'volley', 4, 1.6, Icons.content_cut),
    Skill('Maelstrom', 'spin', 6, 2.8, Icons.cyclone),
    Skill('Blink', 'rush', 2.5, 1.8, Icons.double_arrow),
  ]),
];

const skinNames = ['Classic', 'Dark Phoenix', 'Frost Guard', 'Golden Oath'];
const skinColors = [null, Color(0xFFFF3B6B), Color(0xFF7FD8FF), Color(0xFFFFCB45)];
const skinPrices = [0, 60, 90, 150];

class Realm {
  const Realm(this.name, this.boss, this.top, this.mid, this.far, this.near, this.glow, this.weather);
  final String name, boss, weather;
  final Color top, mid, far, near, glow;
}

const realms = [
  Realm('Spirit Forest', 'Fenrak the Alpha', Color(0xFF1E3D38), Color(0xFFA9C99A), Color(0xFF5C8066), Color(0xFF17291F), Color(0xFFD8FFD0), 'leaf'),
  Realm('Dusk Citadel', 'The Hollow Reaper', Color(0xFF5A2E55), Color(0xFFFFB35C), Color(0xFF9A5A55), Color(0xFF2A1520), Color(0xFFFFE08A), 'ash'),
  Realm('Frozen Peaks', 'Ymgar Stonehide', Color(0xFF34557A), Color(0xFFCBE4F2), Color(0xFF7D9DBB), Color(0xFF16263A), Color(0xFFFFFFFF), 'snow'),
  Realm('Ember Caldera', 'Ignar the Wyrm', Color(0xFF16060A), Color(0xFFC2401C), Color(0xFF5A1C14), Color(0xFF160808), Color(0xFFFF9A3C), 'ember'),
  Realm('Void Throne', 'Queen Nhalia', Color(0xFF05030F), Color(0xFF4A2A86), Color(0xFF241548), Color(0xFF0B0618), Color(0xFFC9A0FF), 'mote'),
];

// ---------------------------------------------------------------- battle model

class Unit {
  Unit(this.kind, this.x, this.hp, this.atk, this.speed, this.size) : max = hp;
  final String kind;
  double x, hp, atk, speed, size;
  final double max;
  double y = 0, vx = 0, vy = 0, face = -1, t = rand(0, 9);
  double attack = -1, hurt = 0, cool = 1, dead = 0;
  bool struck = false, boss = false;
}

class Shot {
  Shot(this.x, this.y, this.vx, this.damage, this.color, this.mine, this.size);
  double x, y, vx, damage, size, life = 1.6;
  Color color;
  bool mine;
  final hitList = <Unit>{};
}

class Fx {
  Fx(this.kind, this.x, this.y, this.color, {this.vx = 0, this.vy = 0, this.life = .5, this.size = 3, this.text = ''}) : max = life;
  final String kind, text;
  double x, y, vx, vy, life, size;
  final double max;
  final Color color;
}

class Battle {
  Battle(this.hero, this.accent, this.level, List<int> upgrades, this.sound) {
    final h = heroes[hero];
    maxHp = h.hp * (1 + upgrades[0] * .12);
    hp = maxHp;
    atk = h.atk * (1 + upgrades[1] * .1);
    armor = upgrades[2] * .06;
    speed = h.speed * (1 + upgrades[3] * .05);
  }
  final int hero, level;
  final Color accent;
  final void Function(String) sound;
  int get realm => level ~/ 4;
  late double maxHp, hp, atk, armor, speed;
  double x = 0, y = 0, vy = 0, face = 1, time = 0, camera = 0, shake = 0;
  double attack = -1, cast = -1, hurt = 0, dash = 0, dashCool = 0, safe = 0, energy = 100;
  int step = 0, kills = 0, spawned = 0, combo = 0, bestCombo = 0;
  double comboTime = 0, spawnWait = 1, banner = 2.5, endWait = 0;
  String bannerText = 'FIGHT';
  bool bossOut = false, won = false, lost = false, struck = false;
  double moveDir = 0;
  int jumps = 0;
  final cools = [0.0, 0.0, 0.0, 0.0];
  final units = <Unit>[];
  final shots = <Shot>[];
  final fx = <Fx>[];
  static const goal = 20;

  bool get over => (won || lost) && endWait <= 0;

  void jump() {
    if (jumps >= 2 || lost) return;
    vy = -430;
    jumps++;
    sound('jump');
    burst(x, ground, Colors.white38, 8);
  }

  void roll() {
    if (dashCool > 0 || lost) return;
    dash = .22;
    dashCool = .9;
    safe = math.max(safe, .35);
    sound('swing');
  }

  void strike() {
    if (attack >= 0 || cast >= 0 || lost) return;
    attack = 0;
    struck = false;
    step = comboTime > 0 ? (step + 1) % 3 : 0;
    sound(heroes[hero].weapon == 'bow' ? 'arrow' : 'swing');
  }

  void skill(int i) {
    final s = heroes[hero].skills[i];
    if (cools[i] > 0 || cast >= 0 || energy < 20 || lost || won) return;
    cools[i] = s.cool;
    energy -= 20;
    cast = 0;
    attack = -1;
    sound(heroes[hero].sound);
    final power = atk * s.power;
    switch (s.kind) {
      case 'wave':
        shots.add(Shot(x + face * 30, y - 55, face * 520, power, accent, true, 36));
      case 'volley':
        for (var k = -2; k <= 2; k++) {
          shots.add(Shot(x + face * 20, y - 55 + k * 17, face * (480 - k.abs() * 40), power, accent, true, 14));
        }
      case 'strike':
        final targets = units.where((u) => u.dead == 0 && (u.x - x).abs() < 380).toList();
        final spots = [for (final u in targets) u.x];
        while (spots.length < 3) {
          spots.add(x + face * (70 + spots.length * 85));
        }
        for (final px in spots) {
          fx.add(Fx('pillar', px, ground, accent, life: .55, size: 26));
          burst(px, ground - 10, accent, 14);
        }
        for (final u in targets) {
          damage(u, power);
        }
        shake = .45;
      case 'spin':
        fx.add(Fx('ring', x, y - 50, accent, life: .5, size: 150));
        for (final u in units) {
          if ((u.x - x).abs() < 140 + u.size * 20) damage(u, power);
        }
        shake = .25;
      case 'rush':
        final from = x;
        x += face * 190;
        safe = .5;
        fx.add(Fx('trail', from, y - 50, accent, vx: x, life: .35, size: 16));
        for (final u in units) {
          if (u.x >= math.min(from, x) - 30 && u.x <= math.max(from, x) + 30) damage(u, power);
        }
    }
  }

  void burst(double px, double py, Color c, int n) {
    for (var i = 0; i < n; i++) {
      fx.add(Fx('spark', px, py, c, vx: rand(-220, 220), vy: rand(-260, 80), life: rand(.2, .6), size: rand(1.5, 4)));
    }
  }

  void damage(Unit u, double amount) {
    if (u.dead > 0) return;
    final crit = rng.nextDouble() < .15;
    final d = amount * rand(.85, 1.15) * (crit ? 1.8 : 1);
    u.hp -= d;
    u.hurt = .18;
    if (!u.boss) u.x += (u.x > x ? 1 : -1) * 14;
    fx.add(Fx('num', u.x + rand(-15, 15), ground - 80 * u.size, crit ? gold : Colors.redAccent, vy: -55, life: .8, size: crit ? 26 : 19, text: '${d.round()}'));
    fx.add(Fx('flash', u.x, ground - 50 * u.size, accent, life: .18, size: 26));
    burst(u.x, ground - 50 * u.size, accent, 6);
    combo++;
    comboTime = 1.6;
    bestCombo = math.max(bestCombo, combo);
    energy = math.min(100.0, energy + 4);
    sound('hit');
    if (u.hp <= 0) {
      u.dead = .001;
      burst(u.x, ground - 40 * u.size, const Color(0xFFB04CFF), u.boss ? 80 : 18);
      if (u.boss) {
        won = true;
        endWait = 2.2;
        shake = .8;
        bannerText = 'VICTORY';
        banner = 3;
      } else {
        kills++;
      }
    }
  }

  void harm(double amount) {
    if (safe > 0 || lost || won) return;
    final d = amount * (1 - armor);
    hp -= d;
    hurt = .25;
    safe = .5;
    shake = .2;
    combo = 0;
    sound('hurt');
    fx.add(Fx('num', x, y - 110, Colors.white, vy: -50, life: .7, size: 17, text: '-${d.round()}'));
    if (hp <= 0) {
      hp = 0;
      lost = true;
      endWait = 1.6;
    }
  }

  void spawn() {
    final power = 1 + level * .16;
    final kinds = ['bone', 'bone', 'archer', 'hound', 'wraith'];
    final kind = kinds[rng.nextInt(math.min(kinds.length, 3 + realm))];
    final side = rng.nextDouble() < .7 ? 1 : -1;
    final u = switch (kind) {
      'archer' => Unit(kind, 0, 55 * power, 22 * power, 45, 1),
      'hound' => Unit(kind, 0, 60 * power, 26 * power, 115, .9),
      'wraith' => Unit(kind, 0, 110 * power, 34 * power, 55, 1.15),
      _ => Unit(kind, 0, 80 * power, 24 * power, 62, 1),
    };
    u.x = x + side * rand(430, 560);
    units.add(u);
    spawned++;
  }

  void spawnBoss() {
    bossOut = true;
    final power = 1 + level * .16;
    final u = Unit('boss$realm', x + 460, 1500 * power * (1 + (level % 4) * .15), 55 * power, 55, 2.1)..boss = true;
    units.add(u);
    bannerText = realms[realm].boss;
    banner = 3;
    shake = .7;
    sound('roar');
  }

  void update(double dt) {
    time += dt;
    shake = math.max(0, shake - dt);
    banner = math.max(0, banner - dt);
    endWait = math.max(0, endWait - dt);
    hurt = math.max(0, hurt - dt);
    safe = math.max(0, safe - dt);
    dashCool = math.max(0, dashCool - dt);
    comboTime = math.max(0, comboTime - dt);
    if (comboTime == 0) combo = 0;
    energy = math.min(100.0, energy + dt * 9);
    for (var i = 0; i < 4; i++) {
      cools[i] = math.max(0, cools[i] - dt);
    }
    final weapon = heroes[hero].weapon;
    if (!lost) {
      if (moveDir != 0) face = moveDir;
      var v = moveDir * speed;
      if (attack >= 0) v *= .35;
      if (dash > 0) {
        dash -= dt;
        v = face * 600;
      }
      x += v * dt;
      vy += 1100 * dt;
      y += vy * dt;
      if (y >= 0) {
        y = 0;
        vy = 0;
        jumps = 0;
      }
    }
    if (attack >= 0) {
      attack += dt / .34;
      if (!struck && attack > .45) {
        struck = true;
        final mult = step == 2 ? 1.7 : 1.0;
        if (weapon == 'bow') {
          shots.add(Shot(x + face * 30, y - 58, face * 620, atk * mult, accent, true, 14));
        } else {
          final reach = weapon == 'claws' ? 85.0 : (weapon == 'spear' || weapon == 'scythe' ? 125.0 : 105.0);
          fx.add(Fx('arc', x + face * 25, y - 55, accent, vx: face, vy: step.toDouble(), life: .2, size: reach * .72));
          for (final u in units) {
            final d = (u.x - x) * face;
            if (d > -20 && d < reach + u.size * 16 && y > -130) damage(u, atk * mult);
          }
        }
      }
      if (attack >= 1) attack = -1;
    }
    if (cast >= 0) {
      cast += dt / .42;
      if (cast >= 1) cast = -1;
    }

    spawnWait -= dt;
    final alive = units.where((u) => u.dead == 0).length;
    if (!bossOut && spawned < goal && spawnWait <= 0 && alive < 4 + realm ~/ 2) {
      spawn();
      spawnWait = rand(.5, 1.5);
    }
    if (!bossOut && kills >= goal) spawnBoss();

    for (final u in units) {
      u.t += dt;
      if (u.dead > 0) {
        u.dead += dt;
        continue;
      }
      u.hurt = math.max(0, u.hurt - dt);
      u.cool -= dt;
      final dist = (x - u.x).abs();
      if (u.attack < 0) u.face = x > u.x ? 1 : -1;
      final range = u.kind == 'archer' ? 300.0 : 50 + u.size * 28;
      if (u.attack >= 0) {
        u.attack += dt / (u.boss ? 1.1 : .8);
        if (!u.struck && u.attack > .6) {
          u.struck = true;
          if (u.kind == 'archer') {
            shots.add(Shot(u.x + u.face * 20, -55, u.face * 290, u.atk, const Color(0xFFD45CFF), false, 12));
            sound('arrow');
          } else if ((x - u.x) * u.face > -20 && dist < range + 25 && y > -90) {
            harm(u.atk);
          }
          if (u.boss) {
            shake = .3;
            burst(u.x + u.face * 80, ground - 8, realms[realm].glow, 26);
            if (u.hp < u.max * .65) {
              for (final s in [-1.0, 1.0]) {
                shots.add(Shot(u.x + s * 40, -20, s * 260, u.atk * .6, realms[realm].glow, false, 22));
              }
              sound('fire');
            }
          }
        }
        if (u.attack >= 1) {
          u.attack = -1;
          u.cool = u.boss ? rand(.8, 1.6) : rand(1, 2);
        }
      } else if (dist > range) {
        u.x += u.face * u.speed * dt;
      } else if (u.cool <= 0 && !lost) {
        u.attack = 0;
        u.struck = false;
      }
    }
    units.removeWhere((u) => u.dead > .7);

    for (final s in shots) {
      s.x += s.vx * dt;
      s.life -= dt;
      if (s.mine) {
        for (final u in units) {
          if (u.dead == 0 && !s.hitList.contains(u) && (u.x - s.x).abs() < s.size * .6 + u.size * 18) {
            s.hitList.add(u);
            damage(u, s.damage);
          }
        }
      } else if ((s.x - x).abs() < 20 && (s.y - (y - 45)).abs() < 48 && safe == 0) {
        harm(s.damage);
        s.life = 0;
      }
    }
    shots.removeWhere((s) => s.life <= 0);

    final weather = realms[realm].weather;
    if (rng.nextDouble() < dt * 22) {
      final rising = weather == 'ember' || weather == 'mote';
      fx.add(Fx('weather', camera + rand(-480, 480), rising ? ground : -10, realms[realm].glow,
          vx: rand(-40, 10), vy: rising ? rand(-90, -30) : rand(40, 100), life: 4.5, size: rand(1, 3.4)));
    }
    for (final f in fx) {
      f.life -= dt;
      if (f.kind == 'spark') f.vy += 700 * dt;
      if (f.kind == 'spark' || f.kind == 'num' || f.kind == 'weather') {
        f.x += f.vx * dt;
        f.y += f.vy * dt;
      }
    }
    fx.removeWhere((f) => f.life <= 0);
    camera += (x + face * 70 - camera) * math.min(1.0, dt * 4);
  }
}

// ---------------------------------------------------------------- drawing

Paint fill(Color c) => Paint()..color = c;
Paint stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
Paint glow(Color c, double blur) => Paint()
  ..color = c
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

Offset polar(Offset from, double angle, double len) => from + Offset(math.sin(angle) * len, math.cos(angle) * len);

Path poly(List<Offset> p) => Path()..addPolygon(p, true);

/// Tulang meruncing: tebal di pangkal, tipis di ujung.
void limb(Canvas c, Offset a, Offset b, double wa, double wb, Paint p) {
  final d = b - a;
  final len = d.distance == 0 ? 1.0 : d.distance;
  final n = Offset(-d.dy / len, d.dx / len);
  c.drawPath(poly([a + n * wa, b + n * wb, b - n * wb, a - n * wa]), p);
  c.drawCircle(a, wa, p);
  c.drawCircle(b, wb, p);
}

class Look {
  const Look(this.weapon, this.accent, {this.head = 0, this.cape = true, this.thin = false});
  final String weapon;
  final Color accent;
  final int head;
  final bool cape, thin;
}

Look heroLook(int i, Color accent) => Look(heroes[i].weapon, accent, head: i);

/// Kaki di (0,0), menghadap kanan, tinggi sekitar 100.
void figure(Canvas c, Look look, double t, {double run = 0, bool air = false, double attack = -1, double cast = -1, int step = 0, bool flash = false}) {
  final body = fill(flash ? Colors.white : black);
  final edge = stroke(look.accent, 1.6);
  final w = look.thin ? .55 : 1.0;
  final breathe = math.sin(t * 2.6) * 1.2;
  final phase = t * 11;
  final lean = run > 0 ? .28 : (attack >= 0 ? .22 : .04);
  final hip = Offset(0, -46 + (run > 0 ? math.sin(phase * 2).abs() * -3 : breathe * .4));
  final chest = polar(hip, math.pi - lean, 26);
  final neck = polar(chest, math.pi - lean * .6, 6);
  final head = neck + Offset(2, -9);

  List<double> leg(double s) {
    if (air) return s > 0 ? [.9, -1.1] : [-.5, -.9];
    if (run > 0) {
      final a = math.sin(phase + (s > 0 ? 0 : math.pi));
      return [a * .85, -.25 - math.max(0, -a) * 1.1 - (a > 0 ? .3 : 0)];
    }
    if (attack >= 0) return s > 0 ? [.75, -.6] : [-.65, -.15];
    return s > 0 ? [.3, -.25] : [-.3, -.1];
  }

  void drawLeg(double s) {
    final a = leg(s);
    final knee = polar(hip, a[0], 23);
    final foot = polar(knee, a[0] + a[1], 24);
    limb(c, hip, knee, 6.5 * w, 4.2 * w, body);
    limb(c, knee, foot, 4.6 * w, 2.4 * w, body);
    limb(c, foot, foot + const Offset(7, 1), 2.6 * w, 1.4, body);
    c.drawLine(knee + const Offset(1, -2), Offset.lerp(knee, foot, .55)!, edge);
  }

  var front = run > 0 ? math.sin(phase + math.pi) * .7 + .3 : .75 + breathe * .03;
  var back = run > 0 ? math.sin(phase) * .7 - .3 : -.45;
  var blade = front + 1.15;
  if (attack >= 0) {
    final k = Curves.easeOutCubic.transform(attack.clamp(0.0, 1.0));
    final from = step == 1 ? .1 : 3.5, to = step == 1 ? 3.0 : .35;
    front = mix(from, to, k);
    blade = front + (step == 1 ? -.5 : .5);
    if (look.weapon == 'spear') {
      front = 1.57;
      blade = 1.57;
    }
    if (look.weapon == 'bow') {
      front = 1.57;
      back = mix(1.5, -.9, k);
    }
  }
  if (cast >= 0) {
    final k = math.sin(cast.clamp(0.0, 1.0) * math.pi);
    front = mix(.8, 2.7, k);
    back = mix(-.4, -2.2, k);
    blade = front + .4;
  }

  if (look.cape) {
    final flow = run > 0 ? 24.0 : 10.0;
    final wave = math.sin(t * 7) * 6;
    final cape = Path()
      ..moveTo(chest.dx, chest.dy - 4)
      ..quadraticBezierTo(chest.dx - flow - 8, chest.dy + 4 + wave, hip.dx - flow - 20, hip.dy + 12 - wave)
      ..lineTo(hip.dx - flow - 6, hip.dy + 10)
      ..lineTo(hip.dx - flow - 12, hip.dy + 24 + wave * .5)
      ..quadraticBezierTo(hip.dx - 10, hip.dy, chest.dx + 1, chest.dy + 8)
      ..close();
    c.drawPath(cape, body);
    c.drawPath(cape, stroke(look.accent.withValues(alpha: .55), 1.2));
    final scarf = Path()
      ..moveTo(neck.dx, neck.dy)
      ..cubicTo(neck.dx - 18, neck.dy - 8 + wave, neck.dx - 28, neck.dy + 6 - wave, neck.dx - 42 - flow * .5, neck.dy - 3 + wave);
    c.drawPath(scarf, stroke(look.accent, 3.4));
  }

  Offset drawArm(double a, Offset root, double bend) {
    final elbow = polar(root, a - bend, 15);
    final hand = polar(elbow, a + bend * .4, 15);
    limb(c, root, elbow, 4.6 * w, 3 * w, body);
    limb(c, elbow, hand, 3.4 * w, 2 * w, body);
    c.drawCircle(hand, 2.8, body);
    return hand;
  }

  drawLeg(-1);
  final backHand = drawArm(back, chest + const Offset(-5, 1), .35);

  // badan dan zirah
  c.drawPath(poly([chest + const Offset(-10, -5), chest + const Offset(11, -4), hip + const Offset(5, 2), hip + const Offset(-6, 2)]), body);
  limb(c, hip, chest, 5.5 * w, 9 * w, body);
  limb(c, chest, neck, 3.2, 2.6, body);
  c.drawPath(poly([chest + const Offset(-13, -7), chest + const Offset(-2, -9), chest + const Offset(-7, 2)]), body);
  c.drawLine(chest + const Offset(-4, -5), chest + const Offset(8, 3), edge);
  c.drawLine(hip + const Offset(-6, 0), hip + const Offset(6, 1), stroke(look.accent, 2.6));
  c.drawPath(poly([hip + const Offset(-6, 0), hip + const Offset(6, 0), hip + Offset(1 + math.sin(t * 5) * 2, 17)]), body);
  drawLeg(1);

  c.drawOval(Rect.fromCenter(center: head, width: 15 * w + 1, height: 17), body);
  switch (look.head) {
    case 0: // rambut jabrik
      c.drawPath(poly([head + const Offset(-7, -2), head + const Offset(-19, -10), head + const Offset(-8, -8), head + const Offset(-10, -19), head + const Offset(0, -9), head + const Offset(6, -15), head + const Offset(8, -3)]), body);
    case 1: // mahkota duri
      for (var i = 0; i < 4; i++) {
        c.drawPath(poly([head + Offset(-7 + i * 3.6, -5), head + Offset(-20.0 + i * 6, -22 + i * 1.5), head + Offset(-2.0 + i * 3, -7)]), body);
      }
      c.drawLine(head + const Offset(-6, 0), head + Offset(-22, 12 + math.sin(t * 4) * 3), stroke(black, 4));
    case 2: // tudung
      c.drawPath(poly([head + const Offset(9, -3), head + const Offset(1, -14), head + const Offset(-12, -7), head + const Offset(-13, 9), head + const Offset(-4, 3)]), body);
      c.drawLine(head + const Offset(1, -14), head + const Offset(9, -3), edge);
    case 3: // helm bertanduk
      c.drawPath(poly([head + const Offset(-6, -7), head + const Offset(-17, -18), head + const Offset(-1, -10)]), body);
      c.drawPath(poly([head + const Offset(3, -8), head + const Offset(17, -20), head + const Offset(9, -4)]), body);
    case 4: // telinga runcing
      c.drawPath(poly([head + const Offset(-7, -4), head + const Offset(-13, -22), head + const Offset(-1, -8)]), body);
      c.drawPath(poly([head + const Offset(2, -8), head + const Offset(6, -23), head + const Offset(8, -5)]), body);
    case 5: // tengkorak
      c.drawCircle(head + const Offset(1, -1), 6.5, stroke(const Color(0xFFCFC7B8), 1.4));
  }
  c.drawCircle(head + const Offset(4, -1), 3.6, glow(look.accent, 3));
  c.drawLine(head + const Offset(2.5, -1), head + const Offset(7, -2), stroke(Colors.white, 1.6));

  final hand = drawArm(front, chest + const Offset(5, 0), .25);
  c.drawPath(poly([chest + const Offset(2, -8), chest + const Offset(14, -6), chest + const Offset(9, 3)]), body);
  c.drawLine(chest + const Offset(3, -7), chest + const Offset(13, -5), edge);

  switch (look.weapon) {
    case 'sword':
      final tip = polar(hand, blade, 46);
      final n = Offset(math.cos(blade), -math.sin(blade));
      c.drawLine(hand, tip, glow(look.accent.withValues(alpha: .7), 4)..strokeWidth = 6);
      c.drawPath(poly([polar(hand, blade, 7) + n * 4, polar(hand, blade, 36) + n * 3, tip, polar(hand, blade, 7) - n * 3]), fill(look.accent));
      c.drawLine(polar(hand, blade, 7) + n * 7, polar(hand, blade, 7) - n * 7, stroke(black, 3.4));
      c.drawLine(polar(hand, blade, -7), polar(hand, blade, 7), stroke(black, 3.4));
    case 'scythe':
      final top = polar(hand, blade + .2, 44);
      c.drawLine(polar(hand, blade + .2, -24), top, stroke(black, 3.6));
      final hook = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(polar(top, blade + 1.4, 30).dx, polar(top, blade + 1.4, 30).dy, polar(top, blade + 2.5, 40).dx, polar(top, blade + 2.5, 40).dy)
        ..quadraticBezierTo(polar(top, blade + 1.7, 16).dx, polar(top, blade + 1.7, 16).dy, polar(top, blade + 3.14, 9).dx, polar(top, blade + 3.14, 9).dy)
        ..close();
      c.drawPath(hook, glow(look.accent, 4));
      c.drawPath(hook, body);
      c.drawPath(hook, edge);
    case 'spear':
      final a = attack >= 0 ? 1.57 : blade + .5;
      final shift = attack >= 0 ? math.sin(attack * math.pi) * 22 : 0.0;
      final grip = hand + Offset(shift, 0);
      final tip = polar(grip, a, 52);
      c.drawLine(polar(grip, a, -30), tip, stroke(black, 3.4));
      c.drawPath(poly([polar(tip, a, 18), polar(tip, a + 1.8, 7), polar(tip, a - 1.8, 7)]), fill(look.accent));
      c.drawCircle(tip, 6, glow(look.accent, 5));
    case 'bow':
      final bow = Path()
        ..moveTo(hand.dx - 5, hand.dy - 28)
        ..quadraticBezierTo(hand.dx + 17, hand.dy, hand.dx - 5, hand.dy + 28);
      c.drawPath(bow, stroke(black, 4));
      c.drawPath(bow, stroke(look.accent, 1.2));
      final pull = attack >= 0 && attack < .45 ? backHand : hand + const Offset(-5, 0);
      c.drawPath(Path()..addPolygon([hand + const Offset(-5, -28), pull, hand + const Offset(-5, 28)], false), stroke(Colors.white60, .8));
    case 'claws':
      for (final h in [hand, backHand]) {
        for (var i = -1; i <= 1; i++) {
          c.drawLine(h, polar(h, front + 1.2 + i * .32, 19), stroke(look.accent, 2));
        }
      }
    case 'blade':
      c.drawLine(hand, polar(hand, blade, 38), stroke(black, 5));
      c.drawLine(polar(hand, blade, 8), polar(hand, blade, 36), stroke(look.accent.withValues(alpha: .7), 1.4));
  }
}

const evil = Color(0xFFC04CFF);

void beast(Canvas c, Unit u, Color accent) {
  final body = fill(u.hurt > 0 ? Colors.white : black);
  final run = u.attack < 0 ? math.sin(u.t * 12) : 0.0;
  final lunge = u.attack >= 0 ? math.sin(u.attack * math.pi) * 18 : 0.0;
  c.save();
  c.translate(lunge, 0);
  for (final p in [(-22.0, 1.0), (-14.0, -1.0), (16.0, -1.0), (24.0, 1.0)]) {
    final knee = Offset(p.$1 + run * p.$2 * 10, -16);
    limb(c, Offset(p.$1, -34), knee, 6, 3.5, body);
    limb(c, knee, Offset(knee.dx + run * p.$2 * 8 + 4, -1), 3.5, 2, body);
  }
  limb(c, const Offset(-24, -36), const Offset(16, -42), 11, 16, body);
  for (var i = 0; i < 6; i++) {
    final px = -22.0 + i * 8;
    c.drawPath(poly([Offset(px, -48), Offset(px - 6, -64 - i * 1.5), Offset(px + 8, -52)]), body);
  }
  final jaw = u.attack >= 0 ? math.sin(u.attack * math.pi) * 9 : 2.0;
  c.drawPath(poly([const Offset(18, -56), Offset(48, -50 - jaw * .4), const Offset(26, -42)]), body);
  c.drawPath(poly([const Offset(20, -42), Offset(45, -40 + jaw), const Offset(18, -32)]), body);
  c.drawPath(poly([const Offset(18, -56), const Offset(14, -72), const Offset(28, -56)]), body);
  c.drawLine(const Offset(-24, -40), Offset(-44, -52 + run * 6), stroke(black, 5));
  c.drawCircle(const Offset(30, -50), 4, glow(accent, 3));
  c.drawCircle(const Offset(30, -50), 1.8, fill(Colors.white));
  c.restore();
}

void colossus(Canvas c, Unit u, Color accent) {
  final body = fill(u.hurt > 0 ? Colors.white : black);
  final step = u.attack < 0 ? math.sin(u.t * 4) * 5 : 0.0;
  final swing = u.attack < 0 ? 0.6 : mix(2.9, .2, Curves.easeInCubic.transform(u.attack.clamp(0.0, 1.0)));
  for (final s in [-1.0, 1.0]) {
    c.drawPath(poly([Offset(s * 8, -40), Offset(s * 30 + step * s, -36), Offset(s * 32 + step * s, 0), Offset(s * 10 + step * s, 0)]), body);
  }
  c.drawPath(poly([const Offset(-22, -38), const Offset(-44, -80), const Offset(-20, -108), const Offset(24, -106), const Offset(46, -76), const Offset(22, -38)]), body);
  c.drawPath(poly([const Offset(-6, -106), const Offset(2, -124), const Offset(20, -116), const Offset(20, -102)]), body);
  for (var i = 0; i < 4; i++) {
    final px = -38.0 + i * 13;
    c.drawPath(poly([Offset(px, -90.0 - i * 5), Offset(px - 10, -122.0 - i * 3), Offset(px + 12, -100.0 - i * 4)]), body);
  }
  for (final s in [(-1.0, 1.1), (1.0, swing)]) {
    final root = Offset(s.$1 * 34, -88);
    final elbow = polar(root, s.$2 * .7, 34);
    final hand = polar(elbow, s.$2, 34);
    limb(c, root, elbow, 13, 10, body);
    limb(c, elbow, hand, 11, 15, body);
    c.drawCircle(hand, 15, body);
  }
  c.drawPath(Path()
    ..moveTo(-8, -92)
    ..lineTo(4, -76)
    ..lineTo(-4, -66)
    ..lineTo(10, -48), stroke(accent, 3));
  c.drawCircle(const Offset(11, -113), 6, glow(accent, 4));
  c.drawCircle(const Offset(11, -113), 2.4, fill(Colors.white));
}

void wyrm(Canvas c, Unit u, Color accent) {
  final body = fill(u.hurt > 0 ? Colors.white : black);
  final bite = u.attack < 0 ? 0.0 : math.sin(u.attack * math.pi) * 34;
  final flap = math.sin(u.t * 3.5) * 14;
  c.drawPath(poly([const Offset(-12, -66), Offset(-84, -130 - flap), Offset(-60, -96 - flap * .4), Offset(-90, -84), Offset(-40, -74), const Offset(-18, -48)]), body);
  var last = const Offset(-90, -8);
  for (var i = 1; i <= 8; i++) {
    final p = Offset(-90 + i * 9.5, -8 - i * 5.5 + math.sin(u.t * 3 + i) * 4);
    limb(c, last, p, 2.0 + i * 1.6, 2.0 + i * 1.8, body);
    last = p;
  }
  final head = Offset(34 + bite, -98 + bite * 1.1);
  limb(c, last, Offset(10 + bite * .4, -86), 17, 11, body);
  limb(c, Offset(10 + bite * .4, -86), head, 11, 9, body);
  for (final px in [-26.0, 8.0]) {
    limb(c, Offset(px, -40), Offset(px + 8, -18), 9, 6, body);
    limb(c, Offset(px + 8, -18), Offset(px + 4, 0), 6, 4, body);
  }
  c.drawPath(poly([head + const Offset(-8, -8), head + const Offset(34, -2), head + const Offset(2, 4)]), body);
  c.drawPath(poly([head + const Offset(-4, 4), head + Offset(28, 8 + bite * .25), head + const Offset(-8, 12)]), body);
  c.drawPath(poly([head + const Offset(-8, -6), head + const Offset(-30, -26), head + const Offset(2, -10)]), body);
  c.drawCircle(head + const Offset(6, -3), 6, glow(accent, 4));
  c.drawCircle(head + const Offset(6, -3), 2.2, fill(Colors.white));
  c.drawLine(const Offset(-16, -46), const Offset(8, -62), stroke(accent, 2.4));
}

void drawUnit(Canvas c, Unit u, Color accent) {
  c.save();
  c.translate(u.x, ground);
  c.drawOval(Rect.fromCenter(center: const Offset(0, 2), width: 50 * u.size, height: 9), fill(Colors.black38));
  if (u.dead > 0) {
    final k = math.max(0.0, 1 - u.dead / .7);
    c.scale(1, k);
  }
  c.scale(u.face * u.size, u.size);
  final hit = u.hurt > 0;
  final atk = u.attack;
  final moving = atk < 0 ? 1.0 : 0.0;
  switch (u.kind) {
    case 'hound':
      beast(c, u, evil);
    case 'bone':
      figure(c, const Look('blade', evil, head: 5, cape: false, thin: true), u.t * .7, run: moving, attack: atk, flash: hit);
    case 'archer':
      figure(c, const Look('bow', evil, head: 5, cape: false, thin: true), u.t * .7, attack: atk, flash: hit);
    case 'wraith':
      c.translate(0, -10 + math.sin(u.t * 3) * 6);
      figure(c, const Look('scythe', evil, head: 2), u.t, attack: atk, flash: hit);
    case 'boss0':
      beast(c, u, const Color(0xFFFF4060));
    case 'boss1':
      c.translate(0, -6 + math.sin(u.t * 2) * 5);
      figure(c, const Look('scythe', Color(0xFFFFB02E), head: 2), u.t, attack: atk, flash: hit);
    case 'boss2':
      colossus(c, u, ice);
    case 'boss3':
      wyrm(c, u, const Color(0xFFFF7A20));
    case 'boss4':
      c.drawCircle(const Offset(0, -60), 52, stroke(accent.withValues(alpha: .5), 2));
      for (var i = 0; i < 6; i++) {
        final a = u.t * 1.4 + i * math.pi / 3;
        final p = Offset(math.cos(a) * 52, -60 + math.sin(a) * 52);
        c.drawPath(poly([p + const Offset(0, -9), p + const Offset(4, 0), p + const Offset(0, 9), p + const Offset(-4, 0)]), fill(evil));
      }
      figure(c, const Look('claws', Color(0xFFD9A0FF), head: 1), u.t, attack: atk, cast: atk >= 0 ? atk : -1, flash: hit);
  }
  c.restore();
  if (!u.boss && u.dead == 0) {
    final top = ground - 108 * u.size;
    c.drawRect(Rect.fromLTWH(u.x - 22, top, 44, 4), fill(Colors.black87));
    c.drawRect(Rect.fromLTWH(u.x - 22, top, 44 * math.max(0.0, u.hp / u.max), 4), fill(evil));
  }
}

/// Pemandangan berlapis (parallax). Semua bentuk dihitung dari indeks supaya stabil.
void scenery(Canvas c, Size size, Realm r, int realm, double camera, double time) {
  final s = size.height / 400;
  final width = size.width / s;
  c.save();
  c.scale(s);
  final sky = Rect.fromLTWH(0, 0, width, 400);
  c.drawRect(sky, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: const Alignment(0, .7), colors: [r.top, r.mid]).createShader(sky));
  final moon = Offset(width * .72, 88);
  c.drawCircle(moon, 62, glow(r.glow.withValues(alpha: .35), 30));
  c.drawCircle(moon, 38, fill(r.glow.withValues(alpha: .9)));
  c.drawCircle(moon + const Offset(11, -8), 9, fill(r.mid.withValues(alpha: .25)));

  double seed(int i) {
    final v = math.sin(i * 127.1 + realm * 31.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  void layer(double depth, double gap, void Function(int, double) draw) {
    final shift = camera * depth;
    final first = ((shift - width) / gap).floor();
    for (var i = first; i < first + (width * 2 / gap).ceil() + 2; i++) {
      draw(i, i * gap - shift + width / 2);
    }
  }

  Color tone(double t) => Color.lerp(r.mid, r.far, t)!;

  for (var d = 0; d < 3; d++) {
    final color = d == 0 ? tone(.55) : (d == 1 ? r.far : Color.lerp(r.far, r.near, .6)!);
    final p = fill(color);
    layer(.12 + d * .22, 130.0 - d * 14, (i, x) {
      final k = seed(i + d * 977);
      final base = ground - 6 + d * 3;
      switch (realm) {
        case 0: // pohon raksasa
          final h = 120 + k * 130 + d * 20;
          c.drawPath(poly([Offset(x - 9 - d * 3, base), Offset(x - 4, base - h), Offset(x + 6, base - h), Offset(x + 12 + d * 3, base)]), p);
          for (var b = 0; b < 4; b++) {
            final by = base - h * (.45 + b * .17);
            c.drawLine(Offset(x, by), Offset(x + (b.isEven ? 1 : -1) * (30 + seed(i * 5 + b) * 30), by - 24), stroke(color, 5 - b * .8));
          }
          for (var b = 0; b < 5; b++) {
            c.drawCircle(Offset(x - 45 + b * 22, base - h - 8 + seed(i * 9 + b) * 26), 22 + seed(i + b) * 14, p);
          }
          if (d == 2) {
            for (var v = 0; v < 3; v++) {
              final vx = x + 14 + v * 13;
              c.drawLine(Offset(vx, base - h), Offset(vx + math.sin(time + i + v) * 4, base - h + 60 + v * 14), stroke(color, 1.4));
            }
          }
        case 1: // kota menara
          final h = 70 + k * 120 + d * 12;
          final w = 46 + seed(i * 3) * 34;
          c.drawRect(Rect.fromLTWH(x - w / 2, base - h, w, h), p);
          c.drawPath(poly([Offset(x - w / 2 - 6, base - h), Offset(x, base - h - 30 - seed(i * 7) * 60), Offset(x + w / 2 + 6, base - h)]), p);
          if (d == 2) {
            for (var v = 0; v < 3; v++) {
              c.drawRect(Rect.fromLTWH(x - 14 + v * 11, base - h + 16 + seed(i + v) * 30, 5, 9), fill(r.glow.withValues(alpha: .75)));
            }
          }
        case 2: // gunung salju
          final h = 120 + k * 150 - d * 25;
          c.drawPath(poly([Offset(x - 130, base), Offset(x - 40, base - h * .7), Offset(x, base - h), Offset(x + 35, base - h * .65), Offset(x + 130, base)]), p);
          c.drawPath(poly([Offset(x - 22, base - h * .84), Offset(x, base - h), Offset(x + 19, base - h * .81), Offset(x + 4, base - h * .76)]), fill(Colors.white.withValues(alpha: .85)));
          if (d == 2) c.drawPath(poly([Offset(x + 40, base), Offset(x + 56, base - 70 - k * 30), Offset(x + 72, base)]), fill(r.near));
        case 3: // kawah
          final h = 60 + k * 130;
          c.drawPath(poly([Offset(x - 90, base), Offset(x - 34, base - h * .6), Offset(x - 18, base - h), Offset(x + 14, base - h * .92), Offset(x + 40, base - h * .5), Offset(x + 90, base)]), p);
          if (d == 1) {
            c.drawLine(Offset(x - 6, base - h * .95), Offset(x + 4 + seed(i) * 20, base - 14), stroke(const Color(0xFFFF7A20), 2.4));
            c.drawCircle(Offset(x - 2, base - h), 12, glow(const Color(0xFFFF7A20).withValues(alpha: .7), 10));
          }
        default: // pecahan melayang
          final y = 90 + k * 170 + math.sin(time * .8 + i) * 8;
          final h = 30 + seed(i * 11) * 55;
          c.drawPath(poly([Offset(x, y - h), Offset(x + h * .35, y), Offset(x, y + h * .6), Offset(x - h * .35, y)]), p);
          if (d == 2) c.drawLine(Offset(x, y - h), Offset(x, y + h * .6), stroke(r.glow.withValues(alpha: .7), 1.4));
          if (d == 0) c.drawRect(Rect.fromLTWH(x - 8, base - 180 * k, 16, 180 * k), p);
      }
    });
    c.drawRect(Rect.fromLTWH(0, 190.0 + d * 36, width, 140.0 - d * 36), fill(r.mid.withValues(alpha: .09)));
  }

  c.drawRect(Rect.fromLTWH(0, ground, width, 80), fill(r.near));
  layer(1, 26, (i, x) {
    final k = seed(i + 4001);
    if (realm == 0 || realm == 1) {
      for (var b = -2; b <= 2; b++) {
        c.drawLine(Offset(x + b * 2, ground + 2), Offset(x + b * 5 + math.sin(time * 2 + i) * 2, ground - 6 - k * 12), stroke(r.near, 1.8));
      }
    } else {
      c.drawPath(poly([Offset(x - 12, ground + 2), Offset(x - 2, ground - 3 - k * 9), Offset(x + 13, ground + 2)]), fill(r.near));
    }
    if (k > .72) c.drawOval(Rect.fromCenter(center: Offset(x, ground + 14 + k * 30), width: 20 + k * 14, height: 5), fill(r.far.withValues(alpha: .35)));
    if (realm >= 3 && k < .2) c.drawLine(Offset(x - 9, ground + 8), Offset(x + 8, ground + 20), stroke(r.glow.withValues(alpha: .7), 1.6));
  });
  c.restore();
}

class ArenaPainter extends CustomPainter {
  ArenaPainter(this.b, Listenable repaint) : super(repaint: repaint);
  final Battle b;

  @override
  void paint(Canvas c, Size size) {
    final s = size.height / 400;
    final width = size.width / s;
    final r = realms[b.realm];
    scenery(c, size, r, b.realm, b.camera, b.time);
    c.save();
    c.scale(s);
    final jolt = b.shake > 0 ? Offset(rand(-7, 7) * b.shake, rand(-7, 7) * b.shake) : Offset.zero;
    c.translate(width / 2 - b.camera + jolt.dx, jolt.dy);
    for (final f in b.fx) {
      if (f.kind == 'weather') {
        final paint = fill(f.color.withValues(alpha: .75));
        if (r.weather == 'leaf') {
          c.drawOval(Rect.fromCenter(center: Offset(f.x + math.sin(f.life * 4) * 8, f.y), width: f.size * 3, height: f.size * 1.4), fill(r.near));
        } else {
          c.drawCircle(Offset(f.x, f.y), f.size * .8, paint);
        }
      }
    }
    for (final u in b.units) {
      drawUnit(c, u, r.glow);
    }
    // pahlawan
    c.drawOval(Rect.fromCenter(center: Offset(b.x, ground + 2), width: 46, height: 9), fill(Colors.black45));
    c.save();
    c.translate(b.x, ground + b.y);
    c.scale(b.face, 1);
    if (b.lost) c.rotate(-math.min(1.5, (1.6 - b.endWait) * 2.5));
    if (b.dash > 0) {
      c.drawOval(const Rect.fromLTWH(-90, -70, 80, 40), glow(b.accent.withValues(alpha: .5), 12));
    }
    figure(c, heroLook(b.hero, b.accent), b.time, run: b.moveDir != 0 ? 1 : 0, air: b.y < -2, attack: b.attack, cast: b.cast, step: b.step, flash: b.hurt > .15);
    c.restore();

    for (final shot in b.shots) {
      final p = Offset(shot.x, ground + shot.y);
      final dir = shot.vx.sign;
      c.drawCircle(p, shot.size * .7, glow(shot.color, shot.size * .5));
      c.drawPath(
          poly([p + Offset(dir * shot.size, 0), p + Offset(0, -shot.size * .45), p + Offset(-dir * shot.size * 2.6, 0), p + Offset(0, shot.size * .45)]),
          fill(shot.color));
      c.drawCircle(p, shot.size * .22, fill(Colors.white));
    }

    for (final f in b.fx) {
      final k = (f.life / f.max).clamp(0.0, 1.0);
      final p = Offset(f.x, f.y);
      switch (f.kind) {
        case 'spark':
          c.drawLine(p, p - Offset(f.vx, f.vy) * .025, stroke(f.color.withValues(alpha: k), f.size));
        case 'flash':
          final star = <Offset>[for (var i = 0; i < 12; i++) polar(p, i * math.pi / 6, i.isEven ? f.size * (1.6 - k) : f.size * .2)];
          c.drawCircle(p, f.size * .7, glow(f.color.withValues(alpha: k), 10));
          c.drawPath(poly(star), fill(Colors.white.withValues(alpha: k)));
        case 'arc':
          final rect = Rect.fromCircle(center: p, radius: f.size);
          final flip = f.vy == 1;
          final start = f.vx > 0 ? -1.9 : math.pi + 1.9;
          final sweep = 3.0 * f.vx * (1.2 - k * .4);
          c.drawArc(rect, flip ? start + sweep : start, flip ? -sweep : sweep, false, stroke(f.color.withValues(alpha: k * .8), 16 * k));
          c.drawArc(rect.deflate(7), flip ? start + sweep : start, flip ? -sweep : sweep, false, stroke(Colors.white.withValues(alpha: k), 4 * k));
        case 'ring':
          final radius = f.size * (1.15 - k);
          final rect = Rect.fromCircle(center: p, radius: radius);
          c.drawCircle(p, radius, stroke(f.color.withValues(alpha: k), 18 * k)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
          for (var i = 0; i < 3; i++) {
            c.drawArc(rect.deflate(i * 12.0), (1 - k) * 9 + i * 2.1, 2.2, false, stroke(Colors.white.withValues(alpha: k), 3));
          }
        case 'pillar':
          c.drawRect(Rect.fromLTWH(f.x - f.size * k, -40, f.size * 2 * k, ground + 40), glow(f.color.withValues(alpha: .8 * k), 12));
          final bolt = Path()..moveTo(f.x + rand(-20, 20), -20);
          for (var y = 20.0; y < ground; y += 38) {
            bolt.lineTo(f.x + rand(-18, 18), y);
          }
          bolt.lineTo(f.x, ground);
          c.drawPath(bolt, stroke(Colors.white.withValues(alpha: k), 4 * k));
          c.drawOval(Rect.fromCenter(center: Offset(f.x, ground), width: 120 * (1.2 - k), height: 22 * (1.2 - k)), stroke(f.color.withValues(alpha: k), 4));
        case 'trail':
          c.drawLine(p, Offset(f.vx, f.y), stroke(f.color.withValues(alpha: k * .8), f.size * k * 2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
          c.drawLine(p, Offset(f.vx, f.y), stroke(Colors.white.withValues(alpha: k), f.size * k * .4));
        case 'num':
          final text = TextPainter(
            text: TextSpan(text: f.text, style: TextStyle(fontSize: f.size, fontWeight: FontWeight.w900, color: f.color.withValues(alpha: k), shadows: const [Shadow(blurRadius: 3)])),
            textDirection: TextDirection.ltr,
          )..layout();
          text.paint(c, p - Offset(text.width / 2, text.height / 2));
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant ArenaPainter old) => true;
}

/// Latar + pahlawan hidup untuk lobi, kartu, dan peta.
class StagePainter extends CustomPainter {
  StagePainter(this.realm, this.hero, this.accent, this.clock, {this.card = false}) : super(repaint: clock);
  final int realm, hero;
  final Color accent;
  final ValueNotifier<double> clock;
  final bool card;

  @override
  void paint(Canvas c, Size size) {
    final t = clock.value;
    c.save();
    c.clipRect(Offset.zero & size);
    scenery(c, size, realms[realm], realm, card ? hero * 97.0 : math.sin(t * .12) * 70, t);
    final s = size.height / (card ? 150 : 210);
    c.translate(size.width * (card ? .52 : .25), size.height * (card ? .92 : .82));
    c.scale(s);
    c.drawCircle(const Offset(0, -50), 34, glow(accent.withValues(alpha: .28), 18));
    figure(c, heroLook(hero, accent), t);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant StagePainter old) => old.realm != realm || old.hero != hero || old.accent != accent;
}

// ---------------------------------------------------------------- app

enum Screen { loading, lobby, story, map, fight }

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker ticker;
  SharedPreferences? store;
  final clock = ValueNotifier<double>(0);
  final frame = ValueNotifier<int>(0);
  Screen screen = Screen.loading;
  Battle? battle;
  VideoPlayerController? video;
  Duration last = Duration.zero;

  final music = AudioPlayer();
  final voices = List.generate(6, (_) => AudioPlayer());
  final lastSound = <String, double>{};
  int voice = 0;
  String track = '';
  bool muted = false, paused = false, rewarded = false, storySeen = false;
  double loadTime = 0, burstTime = 0;
  bool videoDone = false;
  int tab = 0, level = 0, stars = 0, reward = 0;
  bool left = false, right = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(tick)..start();
    boot();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    video?.dispose();
    music.dispose();
    for (final v in voices) {
      v.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      video?.play();
      if (video == null) music.resume();
    } else {
      video?.pause();
      music.pause();
      if (screen == Screen.fight) setState(() => paused = true);
    }
  }

  int read(String k, [int d = 0]) => store?.getInt(k) ?? d;
  void write(String k, int v) => store?.setInt(k, v);
  int get coins => read('coins', 500);
  int get gems => read('gems', 40);
  int get hero => read('hero');
  int get unlocked => read('unlocked');
  int skin(int h) => read('skin_$h');
  Color accentOf(int h) => skinColors[skin(h)] ?? heroes[h].accent;
  List<int> get upgrades => [for (var i = 0; i < 4; i++) read('up_${hero}_$i')];

  Future<void> boot() async {
    store = await SharedPreferences.getInstance();
    muted = read('mute') == 1;
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      await music.setReleaseMode(ReleaseMode.loop);
    } catch (_) {}
    await playVideo('assets/loading.mp4', () => videoDone = true);
  }

  Future<void> playVideo(String asset, VoidCallback done) async {
    final v = VideoPlayerController.asset(asset);
    try {
      await v.initialize();
      var finished = false;
      v.addListener(() {
        final s = v.value;
        if (!finished && (s.hasError || (s.duration > Duration.zero && s.position >= s.duration))) {
          finished = true;
          done();
        }
      });
      video = v;
      await v.setVolume(muted ? 0 : 1);
      await v.play();
      if (mounted) setState(() {});
    } catch (_) {
      v.dispose();
      done();
    }
  }

  void dropVideo() {
    final v = video;
    video = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => v?.dispose());
  }

  Future<void> playMusic(String name) async {
    if (track == name) return;
    track = name;
    try {
      var file = '$name.wav';
      try {
        await rootBundle.load('assets/$name.mp3');
        file = '$name.mp3';
      } catch (_) {}
      await music.play(AssetSource(file), volume: muted ? 0 : .5);
    } catch (_) {}
  }

  void sfx(String name) {
    if (muted || clock.value - (lastSound[name] ?? -1) < .07) return;
    lastSound[name] = clock.value;
    voice = (voice + 1) % voices.length;
    voices[voice].play(AssetSource('$name.wav'), volume: .8).catchError((_) {});
  }

  int get percent {
    final v = video?.value;
    final total = v == null || v.duration.inMilliseconds == 0 ? 6.0 : v.duration.inMilliseconds / 1000;
    final now = v == null ? loadTime : v.position.inMilliseconds / 1000;
    final k = (now / (total * .86)).clamp(0.0, 1.0);
    return math.min(99, 10 + (k * 89).floor());
  }

  void tick(Duration now) {
    final dt = ((now - last).inMicroseconds / 1e6).clamp(0.0, .05).toDouble();
    last = now;
    clock.value += dt;
    if (screen == Screen.loading) {
      loadTime += dt;
      if (percent >= 99) burstTime += dt;
      if (videoDone || (video == null && loadTime > 6)) {
        dropVideo();
        screen = Screen.lobby;
        playMusic('menu');
      }
      setState(() {});
      return;
    }
    final b = battle;
    if (screen == Screen.fight && b != null && !paused) {
      b.moveDir = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
      final hadBoss = b.bossOut;
      b.update(dt);
      if (!hadBoss && b.bossOut) playMusic('boss');
      if (b.over && !rewarded) {
        finish(b);
        setState(() {});
      }
      frame.value++;
    }
  }

  void finish(Battle b) {
    rewarded = true;
    stars = !b.won ? 0 : (b.hp > b.maxHp * .65 ? 3 : (b.hp > b.maxHp * .3 ? 2 : 1));
    reward = b.kills * 8 + (b.won ? 250 + b.level * 30 : 0);
    write('coins', coins + reward);
    write('kills', read('kills') + b.kills);
    write('combo', math.max(read('combo'), b.bestCombo));
    if (b.won) {
      write('gems', gems + 5 + stars * 2);
      write('bosses', read('bosses') + 1);
      write('stars_${b.level}', math.max(read('stars_${b.level}'), stars));
      write('unlocked', math.max(unlocked, math.min(19, b.level + 1)));
    }
  }

  void go(Screen s) {
    sfx('click');
    setState(() => screen = s);
    if (s == Screen.lobby || s == Screen.map) playMusic('menu');
  }

  void openMap() {
    if (storySeen) {
      go(Screen.map);
      return;
    }
    storySeen = true;
    music.stop();
    track = '';
    setState(() => screen = Screen.story);
    playVideo('assets/intro_cerita_level.mp4', () {
      if (!mounted) return;
      dropVideo();
      go(Screen.map);
    });
  }

  void start(int l) {
    level = l;
    left = right = paused = rewarded = false;
    battle = Battle(hero, accentOf(hero), l, upgrades, sfx);
    track = '';
    playMusic('battle');
    go(Screen.fight);
  }

  // -------------------------------------------------------------- widgets

  TextStyle type(double size, [Color c = pale]) => TextStyle(
      fontFamily: 'serif', fontSize: size, color: c, fontWeight: FontWeight.w700, letterSpacing: 1, shadows: const [Shadow(blurRadius: 6, color: Colors.black)]);

  Widget button(String label, VoidCallback onTap, {IconData? icon, Color color = rim, bool small = false}) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(3),
          padding: EdgeInsets.symmetric(horizontal: small ? 10 : 20, vertical: small ? 6 : 11),
          decoration: ShapeDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color, Color.lerp(color, black, .6)!]),
            shape: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(9)), side: BorderSide(color: Color(0xAAE8EEF2))),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) Icon(icon, size: small ? 15 : 20, color: pale),
            if (icon != null) const SizedBox(width: 6),
            Text(label, style: type(small ? 12 : 17)),
          ]),
        ),
      );

  Widget wallet() => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.diamond, color: ice, size: 18),
        Text(' $gems   ', style: type(15, ice)),
        const Icon(Icons.monetization_on, color: gold, size: 18),
        Text(' $coins', style: type(15, gold)),
      ]);

  bool pay(int price, {bool useGems = false}) {
    final have = useGems ? gems : coins;
    if (have < price) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: const Duration(seconds: 1), content: Text(useGems ? 'Not enough gems' : 'Not enough coins')));
      return false;
    }
    write(useGems ? 'gems' : 'coins', have - price);
    sfx('click');
    return true;
  }

  Widget loading() {
    final p = percent;
    final boom = p >= 99;
    return Stack(fit: StackFit.expand, children: [
      videoView(),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xEE000000)]))),
      Positioned(
        left: 40,
        right: 40,
        bottom: 20,
        child: Column(children: [
          Text('SHADOW LEGACY', style: type(boom ? 30 + math.sin(burstTime * 9) * 2 : 24)),
          const SizedBox(height: 8),
          SizedBox(height: 34, child: CustomPaint(size: Size.infinite, painter: BarPainter(p / 100, loadTime, boom))),
          Text('$p%', style: type(boom ? 26 : 17, boom ? ice : pale)),
        ]),
      ),
    ]);
  }

  Widget videoView() {
    final v = video;
    if (v == null) return const ColoredBox(color: black);
    return ColoredBox(color: Colors.black, child: Center(child: AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v))));
  }

  Widget stage(int realm) => RepaintBoundary(child: CustomPaint(painter: StagePainter(realm, hero, accentOf(hero), clock)));

  Widget lobby() {
    const tabs = [('PLAY', Icons.home), ('HEROES', Icons.shield), ('COSTUME', Icons.checkroom), ('UPGRADE', Icons.arrow_circle_up), ('QUESTS', Icons.menu_book), ('CHEST', Icons.inventory_2)];
    return Stack(fit: StackFit.expand, children: [
      stage(unlocked ~/ 4),
      SafeArea(
        child: Column(children: [
          Container(
            color: panel,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: Row(children: [
              Text('SHADOW LEGACY', style: type(19)),
              const Spacer(),
              wallet(),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() => muted = !muted);
                  write('mute', muted ? 1 : 0);
                  music.setVolume(muted ? 0 : .5);
                },
                icon: Icon(muted ? Icons.volume_off : Icons.volume_up, color: pale, size: 20),
              ),
            ]),
          ),
          Expanded(child: Padding(padding: const EdgeInsets.all(8), child: page())),
          Container(
            color: panel,
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      sfx('click');
                      setState(() => tab = i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(border: Border(top: BorderSide(width: 3, color: tab == i ? ice : Colors.transparent))),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(tabs[i].$2, size: 20, color: tab == i ? ice : rim),
                        Text(tabs[i].$1, style: type(10, tab == i ? pale : rim)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    ]);
  }

  Widget sheet(Widget child) => Align(
        alignment: Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: .66,
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xCC0A111E), border: Border.all(color: rim)),
            child: child,
          ),
        ),
      );

  Widget page() {
    final h = heroes[hero];
    switch (tab) {
      case 1:
      case 2:
        final costume = tab == 2;
        return sheet(ListView(scrollDirection: Axis.horizontal, children: [
          if (!costume)
            for (var i = 0; i < heroes.length; i++) heroCard(i)
          else
            for (var i = 0; i < skinNames.length; i++) skinCard(i),
        ]));
      case 3:
        const names = ['Vitality', 'Power', 'Guard', 'Swiftness'];
        return sheet(ListView(children: [
          Text('${h.name}  upgrades', style: type(18)),
          for (var i = 0; i < 4; i++)
            row(names[i], upgrades[i] / 10, upgrades[i] >= 10 ? 'MAX' : '${300 + upgrades[i] * 250}', () {
              final n = upgrades[i];
              if (n < 10 && pay(300 + n * 250)) setState(() => write('up_${hero}_$i', n + 1));
            }),
        ]));
      case 4:
        final quests = [
          ('Slay 50 shadows', 'kills', 50, 300), ('Slay 500 shadows', 'kills', 500, 2000),
          ('Defeat 1 boss', 'bosses', 1, 500), ('Defeat 10 bosses', 'bosses', 10, 3000),
          ('Reach a 15 combo', 'combo', 15, 600), ('Reach a 40 combo', 'combo', 40, 1500),
        ];
        return sheet(ListView(children: [
          Text('Quests', style: type(18)),
          for (var i = 0; i < quests.length; i++)
            row(quests[i].$1, (read(quests[i].$2) / quests[i].$3).clamp(0.0, 1.0), read('quest_$i') == 1 ? 'DONE' : '+${quests[i].$4}', () {
              if (read('quest_$i') == 0 && read(quests[i].$2) >= quests[i].$3) {
                sfx('click');
                setState(() {
                  write('quest_$i', 1);
                  write('coins', coins + quests[i].$4);
                });
              }
            }),
        ]));
      case 5:
        final today = DateTime.now().millisecondsSinceEpoch ~/ 86400000;
        final ready = read('daily') != today;
        return sheet(Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.inventory_2, size: 64, color: ready ? gold : rim),
          button(ready ? 'Open daily chest' : 'Come back tomorrow', () {
            if (!ready) return;
            sfx('thunder');
            setState(() {
              write('daily', today);
              write('coins', coins + 400);
              write('gems', gems + 10);
            });
          }, color: ready ? const Color(0xFF9A6A12) : rim),
          const SizedBox(height: 10),
          button('Royal chest: 30 gems', () {
            if (pay(30, useGems: true)) setState(() => write('coins', coins + 1200 + rng.nextInt(1800)));
          }, icon: Icons.auto_awesome),
        ]));
      default:
        return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(h.name, style: type(30, accentOf(hero))),
            Text(h.title, style: type(13)),
          ]),
          const Spacer(),
          button('ENTER THE SHADOWS', openMap, icon: Icons.play_arrow, color: const Color(0xFF1C7FA6)),
        ]);
    }
  }

  Widget row(String name, double value, String action, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: type(13)),
              LinearProgressIndicator(value: value, minHeight: 6, color: const Color(0xFF6FD39A), backgroundColor: Colors.black),
            ]),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 90, child: button(action, onTap, small: true)),
        ]),
      );

  Widget card(int artHero, Color accent, String title, String note, bool selected, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 112,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(border: Border.all(color: selected ? gold : rim, width: selected ? 3 : 1), color: black),
          child: Column(children: [
            Padding(padding: const EdgeInsets.all(3), child: Text(title, style: type(11))),
            Expanded(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: StagePainter(unlocked ~/ 4, artHero, accent, clock, card: true)))),
            Padding(padding: const EdgeInsets.all(4), child: Text(note, textAlign: TextAlign.center, style: type(11, selected ? gold : ice))),
          ]),
        ),
      );

  Widget heroCard(int i) {
    final owned = i == 0 || read('own_hero_$i') == 1;
    final h = heroes[i];
    return card(i, accentOf(i), h.name, owned ? 'HP ${h.hp.round()}  ATK ${h.atk.round()}' : '${h.price} coins', hero == i, () {
      if (!owned && !pay(h.price)) return;
      setState(() {
        if (!owned) write('own_hero_$i', 1);
        write('hero', i);
      });
    });
  }

  Widget skinCard(int i) {
    final owned = i == 0 || read('own_skin_${hero}_$i') == 1;
    return card(hero, skinColors[i] ?? heroes[hero].accent, skinNames[i], owned ? 'Owned' : '${skinPrices[i]} gems', skin(hero) == i, () {
      if (!owned && !pay(skinPrices[i], useGems: true)) return;
      setState(() {
        if (!owned) write('own_skin_${hero}_$i', 1);
        write('skin_$hero', i);
      });
    });
  }

  Widget worldMap() {
    final initial = (unlocked ~/ 4) * 1.0;
    return PageView.builder(
      controller: PageController(initialPage: initial.toInt()),
      itemCount: realms.length,
      itemBuilder: (_, w) => Stack(fit: StackFit.expand, children: [
        stage(w),
        const ColoredBox(color: Color(0x66000000)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(children: [
              Row(children: [button('Back', () => go(Screen.lobby), icon: Icons.arrow_back, small: true), const Spacer(), wallet()]),
              Text(realms[w].name, style: type(30, realms[w].glow)),
              Text('Lord of this realm: ${realms[w].boss}', style: type(12)),
              const Spacer(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [for (var i = 0; i < 4; i++) node(w * 4 + i)]),
              const Spacer(),
              Text('Swipe to travel between realms', style: type(11, Colors.white70)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget node(int l) {
    final open = l <= unlocked;
    final got = read('stars_$l');
    return GestureDetector(
      onTap: open ? () => start(l) : null,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: open ? panel : const Color(0xCC000000),
              border: Border.all(color: l == unlocked ? gold : (open ? ice : rim), width: 2.5),
              boxShadow: [if (l == unlocked) const BoxShadow(color: gold, blurRadius: 18)],
            ),
            child: Transform.rotate(angle: -math.pi / 4, child: Center(child: open ? Text('${l + 1}', style: type(20)) : const Icon(Icons.lock, color: rim))),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [for (var i = 0; i < 3; i++) Icon(Icons.star, size: 16, color: i < got ? gold : Colors.white24)]),
      ]),
    );
  }

  Widget hold(IconData icon, void Function(bool) set, {double size = 62, Color color = rim}) => Listener(
        onPointerDown: (_) => set(true),
        onPointerUp: (_) => set(false),
        onPointerCancel: (_) => set(false),
        child: Container(
          width: size,
          height: size,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color.withValues(alpha: .85), const Color(0xCC071020)]),
            border: Border.all(color: const Color(0xCCBFE6FF), width: 2),
          ),
          child: Icon(icon, color: pale, size: size * .5),
        ),
      );

  Widget fight() {
    final b = battle!;
    final h = heroes[b.hero];
    return Stack(fit: StackFit.expand, children: [
      RepaintBoundary(child: CustomPaint(painter: ArenaPainter(b, frame))),
      SafeArea(
        child: ValueListenableBuilder(
          valueListenable: frame,
          builder: (_, __, ___) => IgnorePointer(child: CustomPaint(size: Size.infinite, painter: HudPainter(b))),
        ),
      ),
      SafeArea(
        child: Stack(children: [
          Positioned(
            right: 4,
            top: 2,
            child: IconButton(
                onPressed: () => setState(() {
                      paused = true;
                      left = right = false;
                    }),
                icon: const Icon(Icons.pause_circle_filled, color: pale, size: 34)),
          ),
          Positioned(
            left: 8,
            bottom: 8,
            child: Row(children: [
              hold(Icons.arrow_left, (v) => left = v, size: 76),
              hold(Icons.arrow_right, (v) => right = v, size: 76),
            ]),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: ValueListenableBuilder(
              valueListenable: frame,
              builder: (_, __, ___) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(children: [
                  hold(Icons.directions_run, (v) {
                    if (v) b.roll();
                  }, size: 48),
                  hold(Icons.keyboard_double_arrow_up, (v) {
                    if (v) b.jump();
                  }, size: 48),
                ]),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Column(children: [
                    Row(children: [skillButton(b, 0), skillButton(b, 1)]),
                    Row(children: [skillButton(b, 2), skillButton(b, 3)]),
                  ]),
                  hold(Icons.sports_mma, (v) {
                    if (v) b.strike();
                  }, size: 88, color: b.accent),
                ]),
              ]),
            ),
          ),
        ]),
      ),
      if (paused)
        overlay('PAUSED', h.title, [
          button('Quit', () => go(Screen.map)),
          button('Restart', () => start(level)),
          button('Resume', () => setState(() => paused = false), color: const Color(0xFF1C7FA6)),
        ])
      else if (rewarded)
        overlay(b.won ? 'VICTORY' : 'FALLEN', '${'★' * stars}${'☆' * (3 - stars)}   ${b.kills} slain   best combo ${b.bestCombo}   +$reward coins', [
          button('Map', () => go(Screen.map)),
          button('Retry', () => start(level)),
          if (b.won && level < 19) button('Next', () => start(level + 1), color: const Color(0xFF1C7FA6)),
          if (!b.won && gems >= 15)
            button('Revive: 15 gems', () {
              if (!pay(15, useGems: true)) return;
              setState(() {
                b.lost = false;
                b.hp = b.maxHp;
                b.safe = 3;
                rewarded = false;
                write('coins', coins - reward);
                write('kills', read('kills') - b.kills);
              });
            }, color: const Color(0xFF7A2A8A)),
        ]),
    ]);
  }

  Widget skillButton(Battle b, int i) {
    final s = heroes[b.hero].skills[i];
    final k = (b.cools[i] / s.cool).clamp(0.0, 1.0);
    return Stack(alignment: Alignment.center, children: [
      hold(s.icon, (v) {
        if (v) b.skill(i);
      }, size: 54, color: b.energy < 20 ? Colors.grey : b.accent),
      if (k > 0) IgnorePointer(child: SizedBox(width: 52, height: 52, child: CircularProgressIndicator(value: k, strokeWidth: 5, color: Colors.black87))),
    ]);
  }

  Widget overlay(String title, String note, List<Widget> actions) => ColoredBox(
        color: const Color(0xC0000000),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title, style: type(44)),
          Text(note, style: type(15, gold)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: actions),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final body = switch (screen) {
      Screen.loading => loading(),
      Screen.lobby => lobby(),
      Screen.story => videoView(),
      Screen.map => worldMap(),
      Screen.fight => fight(),
    };
    return Scaffold(backgroundColor: black, body: body);
  }
}

class BarPainter extends CustomPainter {
  BarPainter(this.value, this.time, this.boom);
  final double value, time;
  final bool boom;

  @override
  void paint(Canvas c, Size size) {
    final y = size.height / 2;
    final end = size.width * value;
    c.drawPath(poly([Offset(0, y), Offset(10, y - 7), Offset(size.width - 10, y - 7), Offset(size.width, y), Offset(size.width - 10, y + 7), Offset(10, y + 7)]), stroke(rim, 1.6));
    final bar = Rect.fromLTWH(8, y - 4, math.max(0.0, end - 16), 8);
    c.drawRect(bar, Paint()..shader = const LinearGradient(colors: [Color(0xFF14506A), ice]).createShader(bar));
    c.drawCircle(Offset(end - 8, y), boom ? 14 + math.sin(time * 14) * 5 : 8, glow(ice, 8));
    c.drawPath(poly([Offset(end - 8, y - 12), Offset(end + 2, y), Offset(end - 8, y + 12), Offset(end - 18, y)]), fill(pale));
    if (boom) {
      // ledakan garis maju saat tertahan di 99
      for (var i = 0; i < 26; i++) {
        final k = (time * 1.7 + i * .137) % 1;
        final px = size.width * k;
        final py = y + math.sin(i * 7.3) * 22 * (1 - k * .5);
        c.drawLine(Offset(px, py), Offset(px + 24 * k + 6, py), stroke(ice.withValues(alpha: 1 - k), 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant BarPainter old) => true;
}

class HudPainter extends CustomPainter {
  HudPainter(this.b);
  final Battle b;

  void label(Canvas c, String text, Offset at, double size, Color color, {bool center = false}) {
    final p = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'serif', fontSize: size, color: color, fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 5)])),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(c, center ? at - Offset(p.width / 2, p.height / 2) : at);
  }

  void bar(Canvas c, Rect r, double v, Color color) {
    c.drawRect(r.inflate(2), fill(panel));
    c.drawRect(Rect.fromLTWH(r.left, r.top, r.width * v.clamp(0.0, 1.0), r.height), fill(color));
    c.drawRect(r.inflate(2), stroke(rim, 1));
  }

  @override
  void paint(Canvas c, Size size) {
    const face = Offset(32, 30);
    c.drawCircle(face, 24, fill(panel));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: face, radius: 23)));
    c.translate(face.dx - 3, face.dy + 70);
    c.scale(.86);
    figure(c, heroLook(b.hero, b.accent), 0);
    c.restore();
    c.drawCircle(face, 24, stroke(b.accent, 2.5));
    bar(c, const Rect.fromLTWH(62, 14, 150, 11), b.hp / b.maxHp, const Color(0xFFE0453A));
    bar(c, const Rect.fromLTWH(62, 31, 118, 7), b.energy / 100, ice);
    label(c, '${heroes[b.hero].name}  LV ${b.level + 1}', const Offset(62, 42), 11, pale);

    // jalur kemajuan menuju bos
    final from = size.width * .36, to = size.width * .72;
    final progress = b.bossOut ? 1.0 : b.kills / Battle.goal * .9;
    c.drawLine(Offset(from, 18), Offset(to, 18), stroke(panel, 6));
    c.drawLine(Offset(from, 18), Offset(from + (to - from) * progress, 18), stroke(ice, 4));
    for (final k in [0.0, .5, 1.0]) {
      c.drawCircle(Offset(from + (to - from) * k, 18), 7, fill(progress >= k ? ice : rim));
    }
    label(c, b.bossOut ? 'BOSS' : '${b.kills} / ${Battle.goal}', Offset((from + to) / 2, 36), 13, pale, center: true);
    for (final u in b.units) {
      if (u.boss && u.dead == 0) {
        bar(c, Rect.fromLTWH(size.width * .25, 56, size.width * .5, 12), u.hp / u.max, const Color(0xFFB03CE0));
        label(c, realms[b.realm].boss, Offset(size.width / 2, 80), 14, gold, center: true);
      }
    }
    if (b.combo > 1) label(c, '${b.combo} HIT', Offset(16, size.height * .34), 26, gold);
    if (b.banner > 0) label(c, b.bannerText, Offset(size.width / 2, size.height * .34), 38, b.bossOut && !b.won ? const Color(0xFFFF6A5A) : pale, center: true);
  }

  @override
  bool shouldRepaint(covariant HudPainter old) => true;
}
