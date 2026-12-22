"""Musique lofi et sons, entièrement synthétisés. python : celui de Blender (numpy). Usage : -- music|amb|sfx"""
import numpy as np, sys, os, wave, subprocess, math
SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/audio'); TMP = sys.argv[-1]
rs = np.random.RandomState(4)
def T(n): return np.arange(int(n)) / SR
def lp(x, fc, order=1):
    """passe-bas par FFT, sans décalage"""
    n = len(x); X = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(n, 1/SR); H = 1/np.sqrt(1 + (f/fc)**(4*order)); return np.fft.irfft(X*(H if x.ndim == 1 else H[:, None]), n, axis=0)
def hp(x, fc): return x - lp(x, fc)
def bp(x, a, b): return lp(hp(x, a), b, 2)
def noise(n): return rs.randn(int(n))
def save(name, x, gain=.85, q=4):
    x = np.asarray(x); x = x if x.ndim == 2 else np.stack([x, x], 1); x = x/np.abs(x).max()*gain; p = os.path.join(TMP, name + '.wav')
    with wave.open(p, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
    enc = ['-c:a', 'libvorbis', '-q:a', str(q)] if HAS else ['-c:a', 'vorbis', '-strict', '-2', '-q:a', str(q+2)]
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p, *enc, os.path.join(OUT, name + '.ogg')], check=True); os.remove(p)
HAS = b'libvorbis' in subprocess.run(['ffmpeg', '-hide_banner', '-encoders'], capture_output=True).stdout
mid = lambda m: 440 * 2**((m-69)/12)
def loop(x, fade):
    """rend la boucle invisible : la fin fond dans le début"""
    n = int(fade*SR); a = x[:-n].copy(); k = np.linspace(0, 1, n); k = k if x.ndim == 1 else k[:, None]; a[:n] = a[:n]*np.sqrt(k) + x[-n:]*np.sqrt(1-k); return a

# ---------- instruments
def rhodes(m, dur, v=1.):
    t = T((dur+1.4)*SR); f = mid(m); e = np.exp(-t*1.5)*np.minimum(1, t/.004); trem = 1+.10*np.sin(2*np.pi*4.6*t)
    x = np.sin(2*np.pi*f*t + 1.1*v*np.exp(-t*3.5)*np.sin(2*np.pi*f*t)) + .22*np.exp(-t*9)*np.sin(2*np.pi*f*7.01*t)*v + .18*np.sin(2*np.pi*f*2*t)*np.exp(-t*3)
    return x*e*trem*v*np.minimum(1, np.maximum(0, (dur+1.4-t)/.8))
def guitar(m, dur, v=1.):
    n = int((dur+.9)*SR); f = mid(m); t = T(n); x = np.zeros(n)
    for h in range(1, 9): x += np.sin(2*np.pi*f*h*t*(1+.0002*h*h)+h)*np.exp(-t*(1.6+h*.9))/h**1.25*abs(math.sin(math.pi*h*.22))
    return x*v*np.minimum(1, t/.003)*1.3
def flute(m, dur, v=1.):
    n = int((dur+.25)*SR); t = T(n); f = mid(m)*(1+.004*np.sin(2*np.pi*5*t)*np.minimum(1, t/.5)); ph = 2*np.pi*np.cumsum(f)/SR
    e = np.minimum(1, t/.09)*np.minimum(1, np.maximum(0, (dur+.25-t)/.25)); return (np.sin(ph)+.18*np.sin(2*ph)+.06*np.sin(3*ph)+.02*noise(n))*e*v*.6
def koto(m, dur, v=1.):
    n = int((dur+1.2)*SR); t = T(n); f = mid(m)*(1+.006*np.exp(-t*18)); ph = 2*np.pi*np.cumsum(f)/SR
    return sum(np.sin(ph*h)*np.exp(-t*(2.2+h*1.3))/h for h in range(1, 7))*np.minimum(1, t/.002)*v*.8
def bass(m, dur, v=1.): t = T(dur*SR); f = mid(m); return np.tanh(1.5*np.sin(2*np.pi*f*t)+.3*np.sin(4*np.pi*f*t))*np.exp(-t*1.1)*np.minimum(1, t/.008)*np.minimum(1, np.maximum(0, (dur-t)/.05))*v
def kick(): t = T(.38*SR); return np.sin(2*np.pi*(46*t+9*(1-np.exp(-t*26))))*np.exp(-t*9.5)
def snare(): t = T(.26*SR); return bp(noise(len(t)), 900, 6500)*np.exp(-t*19)*.7+np.sin(2*np.pi*185*t)*np.exp(-t*26)*.5
def hat(o=False): t = T((.22 if o else .055)*SR); return hp(noise(len(t)), 7000)*np.exp(-t*(16 if o else 75))
def rim(): t = T(.07*SR); return (np.sin(2*np.pi*1750*t)+.5*bp(noise(len(t)), 1500, 5000))*np.exp(-t*85)
def reverb(x, sec=1.6, mix=.22):
    n = int(sec*SR); k = np.stack([noise(n), noise(n)], 1)*np.exp(-T(n)*4.2/sec)[:, None]; k = lp(k, 3800); k /= np.sqrt((k**2).sum(0)); L = len(x)+n; F = 1 << (L-1).bit_length()
    w = np.fft.irfft(np.fft.rfft(x, F, axis=0)*np.fft.rfft(k, F, axis=0), F, axis=0)[:len(x)]; return x*(1-mix)+w*mix*1.6

def track(name, bpm, chords, lead, scale, drums=1., crackle=1., bright=5200, seed=1, swing=.14, sparse=.45):
    global rs; rs = np.random.RandomState(seed); beat = 60/bpm; bar = 4*beat; cyc = len(chords); N = cyc*4; n = int(N*bar*SR); tail = 3*SR; buf = {k: np.zeros((n+tail, 2)) for k in ('keys', 'lead', 'bass', 'dr')}
    def add(b, x, at, pan=0., g=1.):
        i = max(0, int(at*SR)); x = x[:len(buf[b])-i]; buf[b][i:i+len(x), 0] += x*g*math.cos((pan+1)*math.pi/4); buf[b][i:i+len(x), 1] += x*g*math.sin((pan+1)*math.pi/4)
    motif = [(rs.choice([0, .5, 1, 1.5, 2, 2.5, 3, 3.5]), rs.randint(0, 6), rs.choice([.5, 1, 1.5])) for _ in range(5)]
    K, S, H, HO, RM = kick(), snare(), hat(), hat(True), rim()
    for b in range(N):
        c = chords[b % cyc]; t0 = b*bar; sec = b // cyc
        for hit, dur, v in ((0, 2.3, .8), (2.5+rs.choice([0, .5]), 1.2, .5)):
            for q, m in enumerate(c[1:]): add('keys', rhodes(m, dur*beat, v*rs.uniform(.8, 1)), t0+hit*beat+q*.018+rs.uniform(0, .012), -.35+.2*q, .20)
        for at, m, d in ((0, c[0], 1.4), (1.75 if b % 2 else 2, c[0]+(0 if b % 2 else 7), .8), (3, c[0]+12 if rs.rand() < .3 else c[0], .7)): add('bass', bass(m, d*beat, .9), t0+at*beat+.01, 0, .34)
        if sec not in (0,) or b >= cyc-1 or drums < .5:
            g = drums*(1. if sec != 3 or b % cyc < cyc-2 else .4)
            for at in ((0, 2.5) if b % 2 == 0 else (0, 1.75, 2.5)): add('dr', K, t0+at*beat, 0, .72*g)
            for at in (1, 3): add('dr', S if drums > .7 else RM, t0+at*beat+.012, .05, (.34 if drums > .7 else .20)*g)
            for e in range(8): add('dr', HO if e == 7 and b % 4 == 3 else H, t0+(e*.5+(swing if e % 2 else 0))*beat+rs.uniform(0, .008), .25, rs.uniform(.05, .11)*g)
        if sec in (1, 2) or (sec == 3 and b % 2 == 0) or (sec == 0 and b % 4 == 2):
            for at, deg, d in (motif if b % 4 < 2 else [(a, (k+rs.randint(-1, 2)) % 6, d) for a, k, d in motif]):
                if rs.rand() < sparse+.2*(sec == 2): 
                    tones = [m for m in range(67, 86) if (m % 12) in scale]; add('lead', lead(tones[(deg+b//2 % 3) % len(tones)], d*beat, rs.uniform(.5, .9)), t0+(at+(swing if at % 1 else 0))*beat, .3*math.sin(b), .20)
    m = reverb(buf['keys'], 1.8, .26)+reverb(buf['lead'], 2.4, .38)+buf['bass']+reverb(buf['dr'], .5, .10)
    m[:tail] += m[n:n+tail]; m = m[:n]                                   # la réverbération de fin revient au début : boucle parfaite
    t = T(n); L = n/SR; wow = .0022*np.sin(2*np.pi*round(.55*L)/L*t)+.0005*np.sin(2*np.pi*round(6.1*L)/L*t); idx = (np.arange(n)+wow*SR) % n; i0 = idx.astype(int); fr = (idx-i0)[:, None]; m = m[i0]*(1-fr)+m[(i0+1) % n]*fr
    m = np.tanh(lp(m, bright)*1.5)/1.2
    cr = np.zeros(n); p = rs.randint(0, n-60, int(L*13)); 
    for q in p: cr[q:q+40] += rs.uniform(.15, 1)**3*np.exp(-np.arange(40)/6.)*rs.choice([-1, 1])
    cr = lp(cr, 6500)*.13+bp(noise(n), 300, 5000)*.0045; m += (cr*crackle)[:, None]; save(name, m, .80, 4); print(name, round(L), 's', flush=True)

def music(which):
    J = {
     'matin':  dict(bpm=76, chords=[[41, 57, 60, 64, 67], [40, 55, 59, 62, 67], [38, 53, 57, 60, 64], [43, 53, 57, 59, 64], [41, 57, 60, 64, 67], [40, 56, 59, 62, 65], [45, 55, 60, 64, 67], [43, 55, 58, 60, 65]], lead=guitar, scale={0, 2, 4, 7, 9}, drums=.85, seed=3, bright=6200),
     'jour':   dict(bpm=82, chords=[[36, 52, 55, 59, 62], [45, 55, 60, 64, 67], [38, 53, 57, 60, 64], [43, 53, 59, 62, 64]]*2, lead=koto, scale={0, 2, 4, 7, 9}, drums=1., seed=8, bright=6400, sparse=.5),
     'soir':   dict(bpm=70, chords=[[34, 53, 57, 60, 62], [33, 52, 55, 60, 64], [38, 53, 57, 60, 65], [36, 52, 58, 60, 65], [34, 53, 57, 60, 62], [33, 55, 58, 61, 64], [38, 53, 57, 60, 64], [36, 53, 55, 58, 62]], lead=flute, scale={0, 2, 5, 7, 9}, drums=.9, seed=5, bright=4600),
     'nuit':   dict(bpm=62, chords=[[37, 53, 56, 60, 63], [42, 53, 56, 58, 61], [35, 54, 58, 61, 63], [44, 54, 58, 60, 63]]*2, lead=rhodes, scale={1, 3, 5, 8, 10}, drums=.35, seed=11, bright=3600, crackle=1.3, sparse=.35)}
    track(which, **J[which])

def amb():
    n = 24*SR; t = T(n); f = 2*SR; e = lambda r: np.interp(t, np.linspace(0, n/SR, 40), r)
    # cigales : des bandes aiguës qui enflent
    x = sum(bp(noise(n), c-260, c+260)*(.5+.5*np.sin(2*np.pi*r*t+p))**2*(.35+.65*np.clip(np.sin(2*np.pi*t/q+p), 0, 1)) for c, r, p, q in ((4300, 17, 0, 9.), (5200, 23, 2, 13.), (6100, 29, 4, 7.))); save('cigales', loop(np.stack([x, np.roll(x, 900)], 1), 2), .5, 3)
    x = np.zeros((n, 2))
    for k in range(7):
        c, r, p = rs.uniform(3300, 4900), rs.uniform(.8, 1.9), rs.uniform(0, 6); g = np.clip(np.sin(2*np.pi*r*t+p)*3-1.6, 0, 1)*(.5+.5*np.sin(2*np.pi*27*t)); pan = rs.uniform(.15, .85); y = np.sin(2*np.pi*c*t)*g*rs.uniform(.2, 1); x[:, 0] += y*pan; x[:, 1] += y*(1-pan)
    save('grillons', loop(x, 2), .35, 3)
    r = np.stack([noise(n), noise(n)], 1); x = hp(lp(r, 5200), 500)*.35+lp(r, 500)*.5
    for q in rs.randint(0, n-900, 2600): x[q:q+500, rs.randint(2)] += (np.sin(2*np.pi*rs.uniform(900, 3400)*T(500))*np.exp(-np.arange(500)/70.))*rs.uniform(.1, .8)
    save('pluie', loop(x, 2), .6, 3)
    r = np.stack([noise(n), noise(n)], 1); w = (np.clip(np.sin(2*np.pi*t/8), 0, 1)**1.5*.9+np.clip(np.sin(2*np.pi*t/8-1.1), 0, 1)**3*.7+.12)[:, None]; save('vagues', loop(lp(r, 900)*w+hp(lp(r, 4200), 900)*w**2.2*.55, 2), .6, 3)
    g = e(.4+.6*rs.rand(40))[:, None]; save('vent', loop(bp(r, 180, 900)*g, 2), .45, 2)
    x = np.zeros((n, 2))
    for k in range(20):
        i = rs.randint(0, n-2*SR); base = rs.uniform(2300, 4200); pan = rs.uniform(.1, .9)
        for j in range(rs.randint(2, 7)):
            d = rs.uniform(.05, .14); tt = T(d*SR); y = np.sin(2*np.pi*(base*tt+rs.uniform(-3000, 5000)*tt**2))*np.sin(np.pi*tt/d)**2*rs.uniform(.3, 1); q = i+int(j*rs.uniform(.12, .2)*SR); x[q:q+len(y), 0] += y*pan; x[q:q+len(y), 1] += y*(1-pan)
    save('oiseaux', loop(reverb(x, 2, .4), 2), .4, 3); x = bp(noise(n), 60, 320)+.7*np.sin(2*np.pi*46*t)*(1+.3*np.sin(2*np.pi*11.5*t)); save('riviere', loop(np.stack([bp(noise(n), 400, 2600)*(.7+.3*np.sin(2*np.pi*5.5*t+3*np.sin(t))), bp(noise(n), 400, 2600)], 1), 2), .4, 3); save('moteur', loop(lp(x, 500), 1), .6, 2)

def sfx():
    env = lambda n, a, d: np.minimum(1, T(n)/a)*np.exp(-T(n)*d); S = SR
    for k in range(3):
        n = int(.13*S); save(f'pas_herbe{k}', bp(noise(n), 700, 4200)*env(n, .02, 32), .30); save(f'pas_pierre{k}', (bp(noise(n), 250, 2300)+.8*np.sin(2*np.pi*(150+20*k)*T(n)))*env(n, .002, 60), .34); save(f'pas_bois{k}', (np.sin(2*np.pi*(190+18*k)*T(n))+.4*bp(noise(n), 200, 1500))*env(n, .002, 38), .38); n = int(.3*S); save(f'pas_eau{k}', bp(noise(n), 500, 3600)*env(n, .02, 15), .36)
    n = int(.9*S); x = bp(noise(n), 400, 6000)*env(n, .008, 8)
    for q in range(14): i = rs.randint(1000, n-5000); m = 4000; x[i:i+m] += np.sin(2*np.pi*(rs.uniform(600, 1300)*T(m)+3500*T(m)**2))*np.exp(-T(m)*42)*.5
    save('splash', x, .7); n = int(.35*S); t = T(n); save('ricochet', np.sin(2*np.pi*(520*t+1500*t**2))*np.exp(-t*20)+bp(noise(n), 900, 5000)*env(n, .003, 28)*.6, .5)
    n = int(1.3*S); x = np.zeros(n)
    for at, g, f in ((.02, .5, 2100), (.42, 1, 170), (.55, .8, 240), (.66, .5, 205), (.76, .3, 260)): i = int(at*S); m = n-i; x[i:] += (np.sin(2*np.pi*f*T(m))+.5*bp(noise(m), 300, 3000))*np.exp(-T(m)*(24 if f < 1000 else 60))*g
    save('distributeur', x, .7); n = int(.6*S); save('ouvre', hp(noise(n), 2500)*env(n, .002, 14)+np.sin(2*np.pi*1500*T(n))*np.exp(-T(n)*90), .4)
    def meow(f0, f1, f2, d):
        n = int(d*S); t = T(n)/d; f = np.interp(t, [0, .25, .7, 1], [f0, f1, f1*.96, f2])*(1+.012*np.sin(2*np.pi*6*T(n))); ph = 2*np.pi*np.cumsum(f)/S; x = sum(np.sin(ph*h)*np.exp(-((f*h-np.interp(t, [0, .4, 1], [900, 1700, 800]))/900.)**2) for h in range(1, 9)); return x*np.sin(np.pi*np.minimum(1, t*1.02))**.6
    save('miaou0', meow(480, 760, 420, .55), .4); save('miaou1', meow(600, 900, 640, .32), .36); n = int(3.0*S); t = T(n); save('ronron', lp(noise(n), 260)*(.35+.65*np.clip(np.sin(2*np.pi*25*t), 0, 1))*np.sin(np.pi*np.clip(t/3, 0, 1))**.4*(.75+.25*np.sin(2*np.pi*.75*t)), .75)
    n = int(4*S); t = T(n); save('cloche', sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f, a, d in ((392, 1, 1.1), (789, .6, 1.6), (1190, .4, 2.6), (1985, .25, 4), (3010, .12, 7)))*np.minimum(1, t/.002)*(1+.2*np.sin(2*np.pi*3*t)), .6); n = int(2.4*S); t = T(n); save('furin', sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f, a, d in ((2637, 1, 2.6), (5290, .4, 5), (3951, .3, 3.5))), .3)
    n = int(.5*S); t = T(n); save('lumiere', np.sin(2*np.pi*880*t)*np.exp(-t*9)*.5+np.sin(2*np.pi*1318*t)*np.exp(-t*7)*np.minimum(1, t/.05)*.5, .3); save('piece', sum(np.sin(2*np.pi*f*t)*np.exp(-t*14) for f in (2490, 3730, 5210)), .3); n = int(.7*S); t = T(n); x = np.zeros(n)
    for k, f in enumerate((784, 988, 1318)): i = int(k*.09*S); x[i:] += np.sin(2*np.pi*f*T(n-i))*np.exp(-T(n-i)*7)
    save('cadeau', x, .32); n = int(1.3*S); t = T(n); ph = 2*np.pi*np.cumsum(np.interp(t, [0, .3, 1.3], [120, 165, 118]))/S; save('meuh', lp(sum(np.sin(ph*h)/h for h in range(1, 12)), 700)*np.sin(np.pi*t/1.3)**.6, .5); x = np.zeros(int(.7*S))
    for at in (0, .16, .30, .44): i = int(at*S); m = int(.09*S); x[i:i+m] += sum(np.sin(2*np.pi*(620+240*np.sin(np.pi*T(m)/.09))*h*T(m))/h for h in (1, 2, 3))*np.sin(np.pi*T(m)/.09)
    save('cot', x, .3); n = int(.62*S); t = T(n); f = 420+30*np.sign(np.sin(2*np.pi*13*t)); save('beeh', lp(sum(np.sin(2*np.pi*np.cumsum(f)/S*h)/h for h in range(1, 10)), 2200)*np.sin(np.pi*t/.62)**.5, .32)
    n = int(.22*S); x = np.zeros(n); 
    for at in (0, .09): i = int(at*S); m = n-i; x[i:] += hp(noise(m), 1800)*np.exp(-T(m)*70)+np.sin(2*np.pi*900*T(m))*np.exp(-T(m)*80)*.4
    save('photo', x, .5); n = int(1.1*S); t = T(n); save('porte', bp(noise(n), 700, 3800)*np.sin(np.pi*t/1.1)**2*.6+bp(noise(n), 100, 500)*np.exp(-np.abs(t-.95)*40), .4); n = int(.5*S); t = T(n); save('frappe', np.sin(2*np.pi*(95*t+4*(1-np.exp(-t*40))))*np.exp(-t*16)+bp(noise(n), 200, 1600)*np.exp(-t*50)*.5, .5); n = int(.5*S); save('mange', sum(np.roll(bp(noise(n), 500, 3500)*env(n, .004, 40), int(a*S)) for a in (0, .15, .30)), .28)
    n = int(6*S); t = T(n); x = sum(np.sin(2*np.pi*np.cumsum(np.interp(t, [0, 1.5, 3, 4.5, 6], fr))/S)*a for fr, a in (([150, 260, 210, 330, 170], 1), ([302, 524, 424, 664, 344], .3))); y = x*np.sin(np.pi*t/6)**1.2; save('baleine', reverb(np.stack([y, y], 1), 4, .6), .6); save('sonnerie', np.concatenate([(np.sin(2*np.pi*400*t[:S])+np.sin(2*np.pi*450*t[:S]))*(np.sin(2*np.pi*16*t[:S]) > 0), np.zeros(S)]), .3); print('sons ok')
a = sys.argv[sys.argv.index('--')+1]
if a == 'amb': amb(); print('ambiances ok')
elif a == 'sfx': sfx()
else: music(a)
