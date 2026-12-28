"""她还在家 | 近场、无混响拟音，全部激励和材质响应在此生成。

运行 python foley.py [组名 ...]，只复检现有文件则追加 --check。
事件起点为触地、推拉发力、织物起动或初次触碰。每组 6 次独立动作。
单次镯响与袖口摩擦可按剧情复用同一条录音，动作本身不带重复。
"""
import argparse
import hashlib
import wave
from pathlib import Path
from zlib import crc32

import numpy as np
from scipy import signal

SR = 48000
DEST = Path(__file__).resolve().parents[1] / "masters" / "fx"
STEPS = ("step_cement", "step_soil", "step_path", "step_gravel", "step_wood",
         "slipper", "cotton_step", "turn")
CLOTH = ("cloth", "sleeve", "sheet")
DOORS = ("door_open", "door_close", "gate", "window", "cupboard")
SLIDE = ("bolt", "drawer", "pickup")
TIMBER = ("bed_load", "scratch", "coffin", "wood_tick", "bracelet")
TOUCH = ("palm", "bed_release", "quilt")
GROUPS = STEPS + CLOTH + DOORS + SLIDE + TIMBER + TOUCH

# 首个峰大致对应鞋底、板、五金或银镯的最低强响应。参数为听感设计值，非实测。
# 各模态独立阻尼，触点、导纳、接触时长和滑动速度逐次变化。
MODES = {
    "sole":   (88, 135, 249, 375, 633, 994, 1430),
    "plank":  (145, 211, 358, 524, 687, 1087, 1714, 2658, 3942),
    "frame":  (98, 178, 315, 415, 631, 790, 1082, 1718, 2473),
    "hollow": (71, 106, 182, 245, 339, 503, 697, 899, 1726, 2493),
    "rail":   (202, 346, 514, 675, 911, 1597, 1922, 2705, 3560),
    "iron":   (472, 908, 1617, 2429, 3207, 4693, 5286, 7531),
    "silver": (1242, 1377, 3127, 3341, 5971, 6530, 8007),
    "glass":  (337, 539, 745, 1160, 1783, 2963, 4960),
    "nail":   (447, 725, 1208, 1775, 2118, 3129, 4373),
}


def time(seconds):
    return np.arange(max(2, round(seconds * SR))) / SR


def unit(x):
    return x / max(float(np.max(np.abs(x))), 1e-14)


def band(x, low, high, order=2):
    sos = signal.butter(order, (low, high), btype="bandpass", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


class Take:
    def __init__(self, group, index):
        self.rng = np.random.default_rng(crc32(f"home.foley.1/{group}/{index}".encode()))
        self.u = self.rng.uniform
        self.y = np.zeros(3 * SR)
        self.end = 0

    def add(self, t, x, level):
        a = round(t * SR)
        b = a + len(x)
        assert 0 <= a < b <= len(self.y)
        self.y[a:b] += x * level
        self.end = max(self.end, b)

    def contour(self, t, rate, bottom=.23):
        """Roughness contour. Interpolate irregular knots, no periodic envelope."""
        n = max(2, int(t[-1]*rate))
        knots = np.r_[0, np.sort(self.u(0, t[-1], n)), t[-1]]
        return np.interp(t, knots, self.u(bottom, 1, n+2))

    def impulse(self, body, decay, pitch=1, hard=.45):
        t = time(decay*7.5)
        h = np.zeros_like(t)
        for f in MODES[body]:
            freq = f*pitch*self.u(.992, 1.008)
            tau = decay*self.u(.57, 1.03)/(1+freq/3600)
            gain = self.u(.15, 1)/(1 + (freq/(250+hard*2700))**1.2)
            h += gain*np.exp(-t/tau)*np.sin(2*np.pi*freq*t)
        return unit(h)

    def hit(self, at, body, level, decay=.029, pitch=1., hard=.5):
        """有限接触时间，敲击后不锁定弦乐式谐波。"""
        h = self.impulse(body, decay, pitch, hard)
        width = round(self.u(.8, 1.15)*(3 + (1-hard)**3*100))
        force = np.hanning(max(4, width))**1.4
        force *= self.u(.5, 1.4, len(force))
        self.add(at, unit(np.convolve(h, force)), level)
        self.puff(at, level*(.18+.56*hard), .0026+.012*(1-hard),
                  150+1100*hard, 970+10400*hard, .00035)

    def puff(self, at, level, decay, low, high, attack=.0015):
        t = time(decay*6.5)
        x = band(self.rng.normal(size=t.size), low, high)
        x *= -np.expm1(-t/attack)*np.exp(-t/decay)
        self.add(at, unit(x), level)

    def rub(self, at, length, level, low, high, texture=88, shape=.85, edge=.18):
        """滑擦含材质宽带与稀疏纤维/表面颗粒，多时间尺度起伏。"""
        t = time(length)
        phase = np.clip(t/length, 0, 1)
        v = np.sin(np.pi*phase)**shape * self.contour(t, 10, .36)
        micro = self.contour(t, texture, .20)
        x = self.rng.normal(size=t.size)
        grains = np.zeros_like(t)
        ix = self.rng.integers(t.size, size=max(2, int(length*texture*19)))
        grains[ix] = self.rng.laplace(size=ix.size)
        bass = unit(band(x, low, high*.56))
        fine = unit(band(x, high*.31, high, 3))
        rasp = unit(band(grains, low*1.8, high))
        y = ((bass*(1.2-.55*v)+fine*(.37+.67*v)) * micro + rasp*edge)*v
        self.add(at, unit(y), level)

    def drag(self, at, length, body, level, rate, pitch, decay, uneven=.23):
        """Stick-slip. A changing velocity sets each release time on a loaded joint."""
        t = time(length)
        v = self.contour(t, 9, .22)*np.sin(np.pi*t/length)**.65
        jitter = self.contour(t, 95, 1-uneven)
        stress = np.cumsum((.09+v) * jitter*rate/SR)
        ix = np.where(np.diff(np.floor(stress))>0)[0]
        force = np.zeros_like(t)
        force[ix] = (v[ix]**.45)*self.u(.35, 1.12, ix.size)
        h = self.impulse(body, decay, pitch, .72)
        self.add(at, unit(signal.fftconvolve(force, h)), level)

    def grit(self, at, length, level, quantity, cut, ring):
        """碎砾在承重和脱离鞋底时连续错落，硬颗粒带短促二次落地。"""
        for _ in range(quantity):
            p = self.rng.beta(1.45, 2.4)
            t = at+p*length
            a = level * self.u(.13, 1.) * (1-.56*p)
            f = cut*self.u(.32, 1)
            self.puff(t, a, self.u(.0017, .008), f*.19, f, .00027)
            if self.u() < ring:
                self.hit(t, "nail", a*.79, self.u(.003, .008), self.u(.91, 2.35), .88)
                self.puff(t+self.u(.007, .035), a*.4, .0035, f*.25, f)

    def walk(self, group, index):
        u = self.u
        pitch = u(.91, 1.08)*(1.045 if index % 2 else .966)
        if group == "turn":
            # 基本定在原地，前掌承重后跟挪动，动作中无另一完整脚步。
            d = u(.25, .49)
            self.puff(.002, .35, .042, 72, 420, .009)
            self.rub(.012, d, .52, 151, 2050, texture=113)
            self.drag(.032, .68*d, "sole", .23, u(220, 350), pitch*1.7, .009)
            self.rub(d*.61, d*.48, .29, 445, 5100, texture=153)
            self.hit(d*.94, "sole", .23, .014, pitch, .25)
            return
        if group in ("slipper", "cotton_step"):
            cloth = group == "cotton_step"
            d = u(.128, .27)
            self.rub(.001, d, .52, 186, 1950 if cloth else 3420, 122, .63)
            self.puff(.004, .34, .035, 66, 542, .009)
            self.puff(.78*d, .57, .023, 88, 665 if cloth else 1270, .003)
            self.hit(.74*d, "sole", .36, .018, 1.47*pitch, .22 if cloth else .41)
            if not cloth:
                self.hit(.74*d+u(.022,.052), "sole", .48, .012, 2.03*pitch, .53)
                self.rub(.39*d, .65*d, .2, 776, 5200)
            self.rub(d*.81, u(.086,.19), .18, 246, 2590 if cloth else 3850)
            return
        dirt = group == "step_soil"
        path = group == "step_path"
        gravel = group == "step_gravel"
        wood = group == "step_wood"
        # 跑鞋后跟到前掌滚动，脚步松紧和刹擦方向逐次变化。
        roll = u(.047,.108)
        for at, gain in [(.002, 1), (roll, u(.39, .83))]:
            self.puff(at, .66*gain, u(.018, .037), 51, 267 if dirt else 396,
                      .006 if dirt else .0025)
            self.hit(at, "sole", gain*.44, u(.011,.021), pitch, .12 if dirt else .19)
            self.puff(at, gain*(.19 if dirt else .43), u(.009,.016),
                      250, 946 if dirt else 2710, .002)
            if wood:
                self.hit(at+.001, "plank", .62*gain, u(.023,.038), pitch, .42)
                self.hit(at+.006, "frame", .33*gain, .023, pitch, .19)
        if wood:
            self.drag(roll+.028, u(.054,.153), "rail", u(.065,.18), u(95,268), .81,.009)
        if dirt or path or gravel:
            n, cut, level, bounce = ((26, 3360, .14, 0.) if dirt else
                                     (39, 5830, .25, .08) if path else (59, 9690, .42, .33))
            self.grit(.003, 1.77*roll, level, n, cut, bounce)
            self.grit(roll+.047, u(.069,.175), level*.78, n//2, cut, bounce)
        self.rub(.006, roll+u(.078,.14), .41 if dirt else u(.18,.39),
                 108 if dirt else 221, 1560 if dirt else 4090, 112)
        self.rub(roll+u(.036,.09), u(.057,.139), .12, 361, 2320 if dirt else 4720)

    def fabric(self, group):
        u = self.u
        # 身上衣料、卷袖口、大片床单的滑动范围与褶皱数量不同。
        length, hi, folds = {"cloth": (u(.22,.39), 4590, 3),
                             "sleeve": (u(.43,.69), 7750, 5),
                             "sheet": (u(.66,1.14), 3840, 8)}[group]
        self.rub(.001, length, .35, 125, hi*.46, 67,.55)
        self.rub(.002, length*.66, .19, 343, hi, 213,.7,.66)
        for j in range(folds):
            at = .004+(j+u(0,.29))*length/folds
            d = u(.5, 1.54)*length/folds
            self.rub(at, d, u(.29,.74), u(230,519), hi*u(.63,1.2), 181,1.3,.86)
            self.puff(at+.22*d, u(.09,.24), .018, 119, 1206, .009)
        if group == "sleeve":
            self.drag(.025, .63*length, "nail", .12, u(850,1370), 1.19, .0025, .51)
            self.rub(length*.91, .088, .41, 920, 7400, 315,1.3,.83)
        if group == "sheet":
            self.puff(length*.77, .46, .071, 65, 505, .016)
            self.rub(length*.68, .56*length, .51, 137,2240,81)

    def swing(self, group):
        u = self.u
        body, pitch, d, rate = {
            "gate": ("hollow",.92,u(.95,1.38),u(85,220)),
            "window": ("rail",1.12,u(.27,.54),u(214,401)),
            "cupboard": ("plank",1.26,u(.29,.69),u(160,370)),
            "door_open": ("frame",1.,u(.58, .93),u(151,364)),
            "door_close": ("frame",1.,u(.5,.82),u(97,215))
        }[group]
        close, glass = group=="door_close", group=="window"
        self.hit(.003, body, .21 if close else .49,.029,pitch,.42)
        if not close:
            self.hit(.013,"iron", .21,.024, pitch*1.09, .81)
            self.hit(u(.043,.088),body,.24,.019,pitch,.51)
        if glass:
            self.hit(.036,"glass",.27,.053,1.,.65)
        start = .025 if close else .102
        self.rub(start, d, .21, 79, 1660, 73)
        self.drag(start,d,body,.43,rate,pitch,.025)
        self.drag(start+.13*d,d*u(.31,.74),"iron",u(.09,.22),
                  rate*2.09,pitch*.66,.012,.37)
        if group=="gate":
            self.rub(.157, d*.89, .39, 84, 1130, 91)
            self.drag(.184,d*.45,"plank",.22,72,.78,.014)
        stop = start+d
        self.hit(stop,body,.77 if close else .32,.042,pitch,.38)
        self.hit(stop+u(.019,.057),body,.3 if close else .14,.029,pitch,.52)
        self.hit(stop+.032,"iron",.20 if close else .076,.029,pitch,.73)
        if glass:
            self.hit(stop+.008,"glass",.36,.057,.97,.73)
            self.hit(stop+.047,"glass",.14,.025,.97,.59)
        if close:
            self.puff(stop,.58,.051,56,288,.005)

    def slide(self, group):
        u = self.u
        if group == "pickup":
            self.puff(.002,.31,.021,168,968)
            self.hit(.011,"rail",.29,.011,1.15,.42)
            self.rub(.009,u(.085,.157),.4,331,4233)
            self.rub(.089,u(.097,.21),.24,177,2670)
            return
        bolt = group == "bolt"
        body = "plank" if bolt else "frame"
        d = u(.22,.41) if bolt else u(.43,.73)
        self.hit(.002,body,.36,.023,.96,.57)
        self.hit(.031,"iron",.32 if bolt else .11,.025,.87,.81)
        self.rub(.045, d, .37, 175, 3090 if bolt else 2030, 126)
        self.drag(.052, d, body, .35, u(167,269),1.16,.012)
        self.drag(.075,d*.68,"iron" if bolt else "rail",.26,u(120,191),.8,.009)
        self.hit(d+.06,body,.78,.032,1.,.44)
        self.hit(d+.065,"iron" if bolt else body,.34,.029,1.03,.73)
        self.hit(d+u(.088,.143),body,.21,.019,.95,.4)

    def timber(self, group):
        u = self.u
        if group == "wood_tick":
            self.hit(.002,"plank",.62,.029,u(.77,1.21),.63)
            self.hit(.009,"frame",.34,.047,.93,.24)
            self.drag(.003,u(.014,.073),"rail",.26,292,1.,.006)
            if u()<.56:
                self.hit(u(.07,.19),"rail",.18,.017,.84,.74)
        elif group == "bracelet":
            self.hit(.002,"plank",.65,.034,1.12,.56)
            self.hit(.002,"silver",.40,u(.046,.088),1.,.82)
            self.rub(.01, u(.039,.11),.14,323,2380)
        elif group == "scratch":
            d = u(.68,1.26)
            self.hit(.003,"nail",.18,.009,.98,.65)
            self.rub(.009,d,.47,623,6870,176,.63,.84)
            self.drag(.005,d,"plank",.41,u(161,363),1.1,.012,.49)
            self.drag(.013,d*.91,"nail",.32,u(414,757),.96,.007,.45)
            for _ in range(6):
                t = u(.05,d*.98)
                self.hit(t,"rail",u(.08,.22),.007,1.16,.69)
                self.rub(t,u(.021,.066),.19,460,4900)
        else:
            lid = group == "coffin"
            d = u(.89,1.51) if lid else u(.41,.79)
            body = "hollow" if lid else "frame"
            self.puff(.002,.36,.042,54,353,.004)
            self.hit(.007,body,.41,.038,1.,.26)
            self.drag(.009,d,body,.53,u(71,169),.94,.031,.32)
            self.rub(.007,d,.29,85,1230 if lid else 1950,66)
            for i in range(3):
                t = d*(i+u(.02,.39))/3
                self.drag(t,d*u(.12,.32),"plank" if lid else "rail", u(.21,.46),
                          u(86,267),.86,.014,.4)
            if lid:
                # 漆棺侧面铜环受扰，仅留轻微碰撞，给叙事对白留出频带。
                self.hit(.067,"iron",.076,.028,.72,.64)
                self.hit(d+.029,body,.42,.055,.89,.28)
                self.hit(d+.071,"iron",.09,.026,.72,.62)
            else:
                self.hit(.79*d,"plank",.27,.023,1.,.46)
                self.rub(.48*d,.72*d,.18,119,2380,73)

    def touch(self, group):
        u = self.u
        if group == "palm":
            # 一次动作包含两下。首下落点 3 ms，第二下脱开后回落。
            for at, strength in [(.003, 1.), (u(.21,.32), u(.69,.98))]:
                self.puff(at, .47*strength, .017, 146, 823, .0021)
                self.puff(at+.001, .26*strength, .009, 535, 2290, .0011)
                self.puff(at+.004, .09*strength, .006, 1134, 4660, .0014)
                self.rub(at+.013, u(.041,.088), .073*strength, 396, 2590)
        elif group == "quilt":
            # 软被吞掉高频，拍下后棉絮压缩并有一小片被面跟着落下。
            self.puff(.002,.38,.038,69,429,.005)
            self.puff(.004,.67,.021,175,1030,.0025)
            self.puff(.006,.21,.017,615,3147,.002)
            self.rub(.003,u(.119,.213),.31,297,2930,125)
            self.rub(u(.08,.147),u(.128,.259),.19,126,1900,69)
            self.puff(u(.089,.123),.24,.032,75,586,.012)
        else:
            # 木床卸载与铺盖松开。板件受力迅速减小，只留一次榫口归位。
            d = u(.33,.61)
            self.hit(.004,"frame",.24,.038,1.,.22)
            self.drag(.002,d*.73,"frame",.38,u(130,216),1.,.026,.33)
            self.drag(.043,d*.57,"rail",.17,u(166,313),.79,.011,.43)
            self.rub(.002,d,.38,121,2510,96)
            self.puff(.011,.28,.051,61,429,.009)
            self.hit(.79*d,"plank",.11,.022,1.,.45)

    def render(self, group, index):
        if group in STEPS:
            self.walk(group,index)
        elif group in CLOTH:
            self.fabric(group)
        elif group in DOORS:
            self.swing(group)
        elif group in SLIDE:
            self.slide(group)
        elif group in TOUCH:
            self.touch(group)
        else:
            self.timber(group)
        y = band(self.y[:self.end+round(.034*SR)], 32, 15600, 2)
        y = y[:np.flatnonzero(np.abs(unit(y)) > 10**(-67/20))[-1]+481]
        y[:36] *= np.sin(np.linspace(0,np.pi/2,36))**2
        y[-480:] *= np.cos(np.linspace(0,np.pi/2,480))**2
        return unit(y)*10**(self.u(-8.9,-7.4)/20)


def save(path, x, rng):
    # TPDF dither only once on conversion, with zero-valued endpoints.
    pcm = np.rint(x*(2**23-1)+rng.random(x.size)-rng.random(x.size)).astype("<i4")
    pcm[0] = pcm[-1] = 0
    with wave.open(str(path), "wb") as f:
        f.setparams((1,3,SR,0,"NONE","not compressed"))
        f.writeframes(pcm.view("u1").reshape(-1,4)[:,:3].tobytes())


def inspect(path):
    with wave.open(str(path), "rb") as f:
        assert f.getparams()[:3] == (1,3,SR)
        n = f.getnframes()
        raw = f.readframes(n)
    assert len(raw)==3*n
    a = np.frombuffer(raw,dtype=np.uint8).reshape(-1,3).astype(np.int32)
    v = a @ np.array([1,256,65536],dtype=np.int32)
    x = (v<<8).astype(float)/(2**31)
    peak = np.abs(x).max()
    rms = np.mean(x*x)**.5
    onset = np.flatnonzero(np.abs(x) > .025*peak)[0]/SR
    assert .1 < n/SR < 2.8 and 0.33 < peak < .45 and rms>.003, path
    assert x[0]==x[-1]==0 and onset<.04, path
    return hashlib.sha256(raw).digest(), (n/SR,20*np.log10(peak),20*np.log10(rms),onset*1e3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("groups", nargs="*")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if set(args.groups) - set(GROUPS):
        parser.error("可选 " + " ".join(GROUPS))
    DEST.mkdir(exist_ok=True,parents=True)
    stats, hashes = [], set()
    for group in args.groups or GROUPS:
        for i in range(1,7):
            path = DEST / f"{group}_{i:02}.wav"
            if not args.check:
                take = Take(group,i)
                save(path, take.render(group,i), take.rng)
            h, row = inspect(path)
            assert h not in hashes
            stats.append(row)
            hashes.add(h)
    print("Verified files",len(stats),"Duration s, dBFS peak, dBFS RMS, onset ms")
    print(np.round([np.min(stats,axis=0), np.max(stats,axis=0)],3))


if __name__ == "__main__":
    main()
