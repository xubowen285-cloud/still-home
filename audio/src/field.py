"""皖北深秋环境层与路过事件。全部激励均为本地生成，不使用外部片段。

python field.py [组名 ...] 或加 --check 只回读。需要同目录 foley.py。
环境层用整数样点交叉拼接，不要在播放时再添加头尾淡化。
"""
import argparse
import hashlib
from pathlib import Path
import wave
from zlib import crc32

import numpy as np
from scipy import signal

from foley import SR, band, save, time, unit

DEST = Path(__file__).resolve().parents[1] / "masters" / "field"
LOOPS = {"wind": 32.71, "insect": 41.83, "leaves": 22.37, "corn": 21.79,
         "bamboo": 24.53, "car": 36.19}
EVENTS = ("frog", "bird", "motorbike")
TAU = 2 * np.pi


def cycle_phase(frequency):
    return np.cumsum(frequency) * (TAU / SR)


def wavwrite(path, y, rng, loop):
    if not loop:
        save(path, y, rng)
        return
    # 闭环保留自然的首尾值。一次性端点归零会导致每轮出现一个孤立缺口。
    values = np.rint(y * (2**23-1) + rng.random(y.size) - rng.random(y.size)).astype("<i4")
    with wave.open(str(path), "wb") as out:
        out.setparams((1, 3, SR, 0, "NONE", "not compressed"))
        out.writeframes(values.view("u1").reshape(-1, 4)[:, :3].tobytes())


class Field:
    def __init__(self, group, index):
        self.rng = np.random.default_rng(crc32(f"home.field.2/{group}/{index}".encode()))
        self.u = self.rng.uniform
        self.group, self.i = group, index
        if group in LOOPS:
            self.duration = LOOPS[group]+2.45
        elif group == "motorbike":
            self.duration = self.u(7.42, 12.25)
        elif group == "frog":
            self.duration = self.u(1.01, 2.01)
        else:
            self.duration = self.u(.8, 1.96)
        self.t = time(self.duration)
        self.y = np.zeros_like(self.t)

    def add(self, at, x, gain):
        start = round(at*SR)
        count = min(len(x), self.y.size-start)
        if count > 0:
            self.y[start:start+count] += x[:count]*gain

    def texture(self, t, low, high, order=2):
        return unit(band(self.rng.normal(size=len(t)), low, high, order))

    def gust(self, t, rate, minimum=.18):
        count = max(2, int(t[-1]*rate))
        values = self.u(minimum, 1, count+1)
        idx = np.linspace(0, count-.0001, len(t))
        k = idx.astype(int)
        weight = .5-.5*np.cos(np.pi*(idx-k))
        return values[k]*(1-weight) + values[k+1]*weight

    def wind(self):
        t = self.t
        pressure = self.gust(t, .34, .17)
        # 远处平原风团的低声和屋檐缝隙的两条滤波带，避开纯音啸叫。
        self.y += self.texture(t, 49, 214) * (.17+.61*pressure)
        self.y += self.texture(t, 131, 435, 3)*self.gust(t, 1.12)*pressure*.79
        self.y += self.texture(t, 332, 669)*(.194+.27*pressure**1.8)
        self.y += self.texture(t, 632, 2072)*self.gust(t, 2.1)*pressure*.32
        self.y += self.texture(t, 1620, 5510)*self.gust(t, 1.25)*pressure**2*.12

    def insect(self):
        # 小片秋虫的擦翅成簇，个体中心频率和小节长度固定，具体间隔受抖动影响。
        for individual, center in enumerate((4396, 5113, 3892)):
            at = self.u(.14, 3.1)
            while at < self.duration:
                phr = self.rng.integers(2, 6)
                for _ in range(phr):
                    base = center*self.u(.979, 1.018)
                    pressure = (.72, .25, .41)[individual]*self.u(.63, 1.)
                    n = self.rng.integers(3, 6)
                    spacing = self.u(.022, .033)
                    for j in range(n):
                        d = self.u(.011, .019)
                        t = time(d)
                        f = base*(1.017-.027*t/d + self.u(-.009,.009))
                        phi = cycle_phase(f)
                        wavelet = np.sin(phi) + .065*np.sin(phi*2.01)
                        rough = self.texture(t, base*.76, base*1.16)
                        fall = np.sin(np.pi*t/d)**1.13
                        self.add(at+j*spacing, (wavelet+.29*rough)*fall, pressure*self.u(.56, 1))
                    at += self.u(.26, .45)
                at += self.u(1.25, 5.74)

    def vegetation(self):
        t = self.t
        # 湿润的树冠、脱水的宽叶和细密竹叶有不同摩擦频带与颗粒密度。
        low, high, density, width, brittle = {
            "leaves": (362, 5634, 61, .047, .20),
            "corn": (667, 9183, 22, .123, .56),
            "bamboo": (1365, 12824, 79, .029, .29),
        }[self.group]
        wind = self.gust(t, .42, .067)*self.gust(t, 1.38, .26)
        self.y += self.texture(t, low, high)*(.079 + .5*wind)
        self.y += self.texture(t, low*.47, high*.31)*wind*.43
        # 稀疏擦触脉冲激励叶片窄带共振，密度和幅度同时受局部风速影响。
        for _ in range(round(density*self.duration)):
            a = self.u(0, self.duration-.001)
            strength = wind[int(a*SR)]
            if self.u() > .23+strength:
                continue
            d = width*self.u(.31, 1.84)
            v = time(d)
            mu = self.u(.44, 1.09)
            slide = self.texture(v, low*mu, high*mu)
            slide *= np.sin(np.pi*v/d)**self.u(.7, 2.3)
            self.add(a, slide, self.u(.09, .39)*strength)
            if self.u() < brittle:
                freq = self.u(low*.77, low*2.31)
                crack = np.exp(-v/.0036)*np.sin(TAU*freq*v)
                self.add(a+d*.49, crack, strength*self.u(.067, .21))
        if self.group == "bamboo":
            for a in self.u(.15, self.duration-.24, 11):
                v = time(.17)
                y = sum(np.sin(TAU*f*v)*np.exp(-v/self.u(.009,.029))
                        for f in (367, 539, 873, 1591, 2781))
                self.add(a, unit(y), .063+.174*wind[int(a*SR)])
        if self.group == "corn":
            for a in self.u(.1, self.duration-.6, 16):
                v = time(self.u(.21, .57))
                y = self.texture(v, 426, 3015)*self.gust(v, 45, .07)
                self.add(a, y*np.sin(np.pi*v/v[-1]), self.u(.1, .31))

    def car(self):
        t = self.t
        # 匀速乡路。四缸四冲程，转速缓慢浮动；车厢过滤路噪，接缝传到前后轴。
        load = self.gust(t, .23, .24)
        rpm = 1570 + 465*load + self.gust(t, 1.6)*44
        phi = cycle_phase(rpm/60)
        for ratio, level in ((1, .04), (2, .14), (4, .073), (6, .039), (8, .014)):
            self.y += level*np.sin(ratio*phi+self.u(0, TAU))*(.51+.53*load)
        self.y += self.texture(t, 38, 131)*(.47+.26*self.gust(t, 1.39))
        self.y += self.texture(t, 141, 406)*(.31+.34*load)
        self.y += self.texture(t, 591, 1758)*(.061+.18*load)
        self.y += self.texture(t, 848, 4098)*self.gust(t, .87)*.072
        for at in self.u(1.2, self.duration-1.24, 14):
            strength = self.u(.09, .28)
            for offset in (0, self.u(.154, .235)):
                v = time(.24)
                tire = self.texture(v, 43, 314)
                travel = np.sin(TAU*self.u(52,73)*v)*np.exp(-v/.055)
                contact = (tire*np.exp(-v/.035)+.42*travel)*(1-np.exp(-v/.003))
                self.add(at+offset, contact, strength)

    def frog(self):
        count = 1 + self.i % 3
        for j in range(count):
            d = self.duration/count*self.u(.57, .79)
            t = time(d)
            start = self.u(108, 191)
            f = start*(.91+.24*np.sin(np.pi*(t/d)**.59) + .043*np.sin(TAU*18*t))
            glottal = signal.sawtooth(cycle_phase(f), .17)
            reed = glottal + .54*self.texture(t, 440, 2010)
            formants = unit(band(reed, 399, 625)) + .77*unit(band(reed, 847, 1249))
            pulses = .17+.83*(.5+.5*np.sin(TAU*self.u(20, 34)*t))**1.7
            self.add(.006+j*self.duration/count,
                     formants*pulses*np.sin(np.pi*t/d)**.8, self.u(.61, .96))

    def bird(self):
        # 清晨短促啁啾。避免固定音阶，滑音形状按每次气流独立变化。
        count = 2+self.i % 4
        base = self.u(2250, 3760)
        for j in range(count):
            d = self.duration/count*self.u(.31, .72)
            t = time(d)
            p = t/d
            brake = self.u(.18, .8)
            f = base*(.79+self.u(.25, .72)*np.sin(np.pi*p**brake) + self.u(-.17, .43)*p)
            f *= 1 + self.u(.006, .034)*np.sin(TAU*self.u(21, 57)*t)
            phi = cycle_phase(f)
            rough = self.texture(t, base*.77, base*1.29)
            voice = np.sin(phi) + self.u(.03, .15)*np.sin(2*phi) + .18*rough
            env = np.sin(np.pi*p**.72)**1.3 * self.gust(t, 38, .57)
            self.add(.002+j*self.duration/count, env*voice, self.u(.36, .81))

    def motorbike(self):
        # 小排量四冲程单缸机从村道经过，干声带转速、离合和排气脉冲。
        # 运行时另算方向、距离及多普勒，避免把同一运动叠两次。
        t = self.t
        p = t/self.duration
        throttle = self.gust(t, .61, .42)
        change = .37+self.u(-.09, .12)
        shift = .5 + .5*np.tanh((p-change)*67)
        rpm = self.u(2440, 3160)+p*1890 - shift*914 + 167*throttle + 21*np.sin(TAU*4.6*t)
        phi = cycle_phase(rpm/120)
        ignition = np.maximum(0, np.sin(phi))**17
        motor = unit(band(ignition, 72, 548, 2))
        tin = unit(band(ignition, 403, 1138))
        rough = self.texture(t, 152, 2619)
        gas = 1-.61*np.exp(-((p-change)*49)**2)
        axle = .38*np.sin(2*phi)+.11*np.sin(6*phi)+.051*np.sin(11*phi)
        self.y += ((motor+.21*tin+rough*(.159+.34*ignition))*gas+axle)*throttle
        self.y += self.texture(t, 201, 1489)*.23
        self.y *= np.minimum(1, np.sin(np.pi*p)*3.62)**2

    def render(self):
        if self.group in ("bamboo", "corn", "leaves"):
            self.vegetation()
        else:
            getattr(self, self.group)()
        y = band(self.y, 33, 14900, 2)
        if self.group in LOOPS:
            n = round(LOOPS[self.group]*SR)
            cross = len(y)-n
            theta = np.linspace(0, np.pi/2, cross)
            y[:cross] = y[:cross]*np.sin(theta) + y[n:]*np.cos(theta)
            y = y[:n]
            if self.group == "insect":
                # 保持接口跨过实际虫声，不靠一片静音遮缝。
                onset = np.flatnonzero(np.abs(y)>.25*max(abs(y)))[0]
                y = np.roll(y, -onset)
            else:
                y = np.roll(y, -int(cross*.48))
        else:
            active = np.flatnonzero(np.abs(unit(y))>.00038)
            y = y[max(0, active[0]-128):active[-1]+241]
            y[:96] *= np.sin(np.linspace(0, np.pi/2, 96))**2
            y[-240:] *= np.cos(np.linspace(0, np.pi/2, 240))**2
        return unit(y)*10**(-8/20)


def check(path, group):
    with wave.open(str(path), "rb") as f:
        assert f.getparams()[:3] == (1, 3, SR)
        n = f.getnframes()
        raw = f.readframes(n)
    a = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3).astype(np.int32)
    pcm = a @ np.array([1, 256, 65536], dtype=np.int32)
    x = (pcm << 8).astype(float)/2**31
    peak = np.max(np.abs(x))
    rms = np.mean(x*x)**.5
    assert len(x) == n and abs(20*np.log10(peak)+8) < .01 and rms > .002, path
    if group in LOOPS:
        assert n == round(SR*LOOPS[group]) and n/SR > 12
        neighbors = np.r_[np.diff(x[-4800:]), np.diff(x[:4800])]
        ratio = abs(x[0]-x[-1])/max(abs(neighbors))
        assert ratio < 1, (path, ratio)
        print(group, n/SR, "s, seam step / max ±100 ms", round(ratio, 4))
    else:
        assert x[0] == x[-1] == 0
    return hashlib.sha256(raw).digest(), (n/SR, 20*np.log10(peak), 20*np.log10(rms))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("groups", nargs="*")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    groups = tuple(LOOPS)+EVENTS
    if set(args.groups)-set(groups):
        parser.error("可选 " + " ".join(groups))
    if not args.check:
        DEST.mkdir(parents=True, exist_ok=True)
    stats, hashes = [], set()
    for group in args.groups or groups:
        for i in range(1, 2 if group in LOOPS else 6):
            path = DEST / f"{group}_{i:02}.wav"
            if not args.check:
                take = Field(group, i)
                wavwrite(path, take.render(), take.rng, group in LOOPS)
            digest, row = check(path, group)
            assert digest not in hashes, path
            hashes.add(digest)
            stats.append(row)
    print(len(stats), "unique, total s", round(sum(r[0] for r in stats), 3))
    print("Min/max duration s, peak dBFS, RMS dBFS", np.round([np.min(stats, axis=0), np.max(stats, axis=0)], 3))
