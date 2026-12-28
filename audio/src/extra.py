"""其余互动道具近场干声。复用同目录 foley 的碰撞、摩擦和 24 位输出。

python extra.py [组名 ...] 每组生成五个独立动作，--check 只回读。
合成参数为表演设计值，素材均由本地算法生成，不采样外部录音。
"""
import argparse
from pathlib import Path

import numpy as np
from scipy import signal

from foley import SR, Take, band, inspect, save, time, unit

GROUPS = ("brass_ring", "keys", "marble", "table_drag", "oil", "incense",
          "car_door", "net", "basin", "cork", "bag", "pump", "barefoot", "clock")
DEST = Path(__file__).resolve().parents[1] / "masters" / "props"


class Prop(Take):
    def strike(self, at, modes, gain, decay, pitch=1, hardness=.8):
        """分离触点的干点击与物体衰减。局部阻尼随手握位置改变。"""
        u = self.u
        t = time(6.5*decay)
        wave = np.zeros_like(t)
        for base in modes:
            f = base*pitch*u(.995, 1.005)
            tau = decay*u(.46, 1.08)/(1+f/7900)
            amp = u(.24, 1)/(1+(f/(1600+hardness*4400))**1.45)
            wave += amp*np.exp(-t/tau)*np.sin(2*np.pi*f*t)
        self.add(at, unit(wave), gain)
        self.puff(at, gain*.52, u(.0011, .0034), 500, 3400+hardness*7400, .00018)

    def brass_ring(self, i):
        u = self.u
        modes = (819, 1292, 2234, 3275, 3984, 6360, 7480)
        travel = u(.12, .34)
        self.hit(.001, "rail", .38, .014, 1.19, .82)
        self.drag(.007, travel, "iron", .14, u(132, 258), .84, .006, .42)
        self.strike(.004, modes, .36, .047)
        self.hit(travel, "plank", .57, .032, 1.16)
        self.hit(travel+.007, "glass", .16, .026, 1.31, .65)
        for bounce in range(2+i % 2):
            at = travel + .013 + .096*(1 - .43**bounce)
            self.strike(at, modes, .75*(.39**bounce), u(.045, .079))

    def keys(self, i):
        u = self.u
        # 四把长短不同的钥匙互碰。整串的运动有一到三次方向变化。
        modes = (1393, 1925, 3584, 5350, 5820, 7193, 9251, 11793)
        self.hit(.001, "iron", .28, .013, .77, .88)
        length = u(.24, .52)
        self.rub(.001, length*.76, .11, 510, 5460, 97)
        for j in range(2+i % 3):
            start = .005 + length*j/(2+i % 3) + (u(-.021, .021) if j else 0)
            strength = u(.41, .89)
            for k in self.rng.permutation(4):
                at = start+u(.003, .067)
                self.strike(at, modes, strength*u(.31, .76), u(.016, .049),
                            (.82, 1.17, .94, 1.33)[k])
                self.hit(at+.003, "iron", .12, .008, .83, .85)
        self.strike(length, modes, .19, .041, .82)

    def marble(self, i):
        u = self.u
        # 玻璃球从床底越过小缝，滚动距离决定纹理冲击；收尾速度趋零。
        d = u(.85, 1.71)
        t = time(d)
        r = u(.0073, .0091)
        v = u(.74, 1.36)*(1 - t/d)**1.1
        x = np.cumsum(v)/SR
        gates = np.flatnonzero(np.diff(np.floor(x/(2*np.pi*r))) > 0)
        force = np.zeros_like(t)
        force[gates] = v[gates]*u(.63, 1.16, len(gates))
        specks = self.rng.integers(len(t), size=round(d*790))
        force[specks] += v[specks]**1.4 * self.rng.normal(0, .27, len(specks))
        res = self.impulse("rail", .007, 1.39, .72)
        self.add(.002, unit(signal.fftconvolve(force, res)), .51)
        self.hit(.002, "glass", .44, .009, 1.62, .98)
        self.rub(.001, d*.96, .18, 326, 4560, 285, .56)
        for frac in np.sort(u(.06, .82, 1+i % 3)):
            self.hit(d*frac, "nail", .48*(1-frac), .005, .9, .81)
            self.hit(d*frac+.012, "glass", .22*(1-frac), .006, 1.65, .98)

    def table_drag(self, i):
        u = self.u
        d = u(.21, .43)
        self.hit(.001, "hollow", .51, .032, .85, .29)
        # 两条承重腿在粗水泥上先后脱粘，桌板把低频传到餐具旁。
        for lag in (.004, u(.019, .056)):
            self.drag(lag, d, "frame", .6, u(83, 208), .82, .019, .46)
            self.rub(lag, d, .31, 130, 2760, 97, .59, .48)
            self.grit(lag, d, .21, 20+i, 3980, .11)
        self.hit(d+.039, "plank", .38, .026, .74, .25)

    def oil(self, i):
        u = self.u
        # 窄口瓶间断进气，接着细流在青釉灯里逐渐变浅，最后一滴单独落下。
        d = u(.72, 1.22)
        self.puff(.001, .29, .025, 91, 1360, .004)
        self.rub(.014, d, .31, 370, 3350, 67, .7)
        for j in range(3+i % 3):
            t = time(.102)
            at = .011+j*d/(3+i % 3)
            f = u(179, 288)*(1+.43*(1-np.exp(-t/.011)))
            self.add(at, np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.017), u(.26, .53))
            self.puff(at, .21, .012, 230, 1592)
        for a in list(np.sort(u(.054, d, 36+i*2))) + [d+u(.112, .187)]:
            t = time(.041)
            start = u(668, 1375) * (1+.3*a/d)
            f = start*(1+.52*(1-np.exp(-t/.0048)))
            drop = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.0055)
            self.add(a, drop*(1-np.exp(-t/.0005)), u(.05, .18))
            self.puff(a, .092, .0037, 620, 3970, .00051)

    def incense(self, i):
        u = self.u
        # 划火柴的粗糙摩擦，头药先后燃起，接着线香头轻微爆裂。
        d = u(.083, .159)
        self.puff(.001, .29, .006, 1389, 8050, .0005)
        self.rub(.001, d, .86, 944, 12830, 278, .42, .7)
        self.grit(.002, d, .29, 31, 11200, .12)
        self.puff(d*.73, .56, u(.078, .14), 380, 7210, .013)
        self.puff(d*.84, .39, .054, 98, 1591, .012)
        self.rub(d, .35, .108, 825, 7821, 163)
        for at in u(.86*d, d+.41, 19+i):
            self.puff(at, u(.033, .21), u(.00071, .0024), 1220, 9180, .00017)

    def car_door(self, i):
        # t=0 是密封条接触。先车内短压力波，后锁扣双击和门板轻震。
        u = self.u
        self.puff(.001, .67, .046, 37, 227, .006)
        self.strike(.002, (61, 96, 142, 188, 287, 652), .66, .052, u(.95, 1.06), .12)
        latch = u(.004, .012)
        self.hit(latch, "iron", .54, .007, .74, .71)
        self.hit(latch+u(.013, .027), "rail", .33, .013, .9, .66)
        self.puff(latch, .48, .012, 164, 1922)
        for j in range(3+i % 2):
            self.hit(.038+j*.022+u(0,.011), "glass", .148*(.57**j), .012, .76, .46)
        self.puff(.021, .11, .062, 112, 726, .024)

    def net(self, i):
        u = self.u
        # 蚊帐比棉被更轻，细网摩擦有高频微粒和两三道褶子掀开的簌响。
        d = u(.53, .91)
        self.puff(.002, .2, .019, 934, 10816, .002)
        self.rub(.001, d, .37, 1054, 12750, 178, .64, .41)
        self.rub(.014, d*.76, .29, 279, 3085, 93)
        for a in sorted(u(.057, .89*d, 2+i % 3)):
            self.rub(a, u(.059, .19), u(.23, .47), 743, 11800, 278, .7, .58)
        self.puff(d*.84, .15, .056, 490, 7990, .013)

    def basin(self, i):
        u = self.u
        # 手握边沿的搪瓷脸盆，卷边短促打响，宽盆体低阶模态稍长。
        modes = (237, 391, 547, 784, 927, 1450, 1764, 2424, 3852, 4737)
        pitch = u(.971, 1.035)
        self.strike(.001, modes, .63, u(.064, .126), pitch, .64)
        self.puff(.002, .25, .017, 94, 1486)
        self.strike(u(.012, .032), modes, u(.25, .38), .056, pitch)
        self.rub(.009, u(.097, .211), .18, 508, 4751)
        if i % 2:
            self.strike(u(.059, .103), modes, .14, .041, pitch)

    def cork(self, i):
        # 旧暖瓶拔塞。松动短摩擦，负压释放，瓶胆空腔的低音尾。
        u = self.u
        d = u(.103, .211)
        self.puff(.001, .17, .012, 172, 1680)
        self.rub(.001, d, .32, 247, 4374, 113)
        self.drag(.004, d*.91, "rail", .11, u(222, 337), .75, .006)
        self.puff(d, .46, .016, 133, 1918, .002)
        self.strike(d, (147, 403, 686, 1272), .68, .033, u(.84, 1.16), .27)
        self.hit(d+.006, "glass", .105, .016, .86, .66)

    def bag(self, i):
        # 提起装豆浆的薄塑料袋，褶子错开弹开，结束可跟随手势戛然而止。
        u = self.u
        d = u(.44, .71)
        self.rub(.001, d, .26, 609, 11478, 203, .61, .73)
        self.puff(.002, .21, .011, 1263, 12400)
        for at in (0, d*.39, d*.67):
            self.grit(at, d*.34, u(.23, .39), 43+i, 12214, .0)
            self.puff(at+.011, .2, .051, 433, 3270)
        for at in u(.014, d*.94, 23+i):
            self.puff(at, u(.097, .31), u(.001, .007), 901, 13468, .00012)

    def pump(self, i):
        # 压水井单次压杆行程。铁轴尖涩、连杆顶止、泵腔回音，水另绑 water。
        u = self.u
        d = u(.39, .68)
        self.hit(.001, "iron", .31, .024, .62, .66)
        self.drag(.009, d, "iron", .34, u(199, 308), .84, .016)
        self.rub(.003, d, .33, 245, 5395, 138)
        self.puff(.061, .21, .068, 67, 548)
        self.strike(d, (138, 288, 484, 741, 1204, 1860, 3639), .7, .061, .92)
        self.hit(d+.019, "iron", .27, .029, .78, .78)

    def barefoot(self, i):
        # 脚跟肉垫、前掌轻拍和趾端脱离。床边松板由脚下木料另起响应。
        u = self.u
        d = u(.054, .117)
        self.puff(.001, .42, .024, 57, 326, .003)
        self.hit(.004, "sole", .26, .022, .75, .17)
        self.puff(d, .33, .011, 138, 2038, .001)
        self.puff(d+.003, .13, .004, 615, 4869, .0007)
        self.rub(d+.008, .12, .088, 188, 2635, 68)
        for at in u(d+.06, d+.16, 4):
            self.puff(at, .046, .005, 627, 3759, .00025)

    def clock(self, i):
        # 塑料挂钟步进机芯单跳，脚本按世界时钟触发。
        u = self.u
        self.hit(.001, "rail", .45, .008, 1.4, .87)
        self.hit(u(.016, .027), "nail", .31, .007, .96, .84)
        self.strike(.002, (231, 437, 915, 2077), .19, .022, 1, .6)
        self.puff(.018, .056, .019, 270, 2511)

    def render_prop(self, group, index):
        getattr(self, group)(index)
        y = band(self.y[:self.end+2400], 32, 15500)
        end = np.flatnonzero(np.abs(unit(y)) > 10**(-68/20))[-1] + 481
        y = y[:end]
        y[:48] *= np.sin(np.linspace(0, np.pi/2, 48))**2
        y[-480:] *= np.cos(np.linspace(0, np.pi/2, 480))**2
        return unit(y) * 10**(-8/20)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("groups", nargs="*")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if set(args.groups) - set(GROUPS):
        parser.error("可选 " + " ".join(GROUPS))
    if not args.check:
        DEST.mkdir(parents=True, exist_ok=True)
    hashes, stats = set(), []
    for group in args.groups or GROUPS:
        for index in range(1, 6):
            path = DEST / f"{group}_{index:02}.wav"
            if not args.check:
                take = Prop(group, index)
                save(path, take.render_prop(group, index), take.rng)
            h, row = inspect(path)
            assert h not in hashes and abs(row[1]+8) < .01, path
            hashes.add(h)
            stats.append(row)
    print(len(stats), "unique PCM. Min/max seconds, peak dBFS, RMS dBFS, onset ms")
    print(np.round([np.min(stats, axis=0), np.max(stats, axis=0)], 3))
