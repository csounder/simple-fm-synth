<CsoundSynthesizer>
<CsOptions>
-odac -d -m0
</CsOptions>
<CsInstruments>
sr = 44100
ksmps = 32
nchnls = 2
0dbfs = 1

gaRvbL init 0
gaRvbR init 0

instr 1
  iFreq = 165
  
  kEnv = expsegr(1, 0.8, 0.3, 1.5, 0.1, 2, 0.0001)
  
  ; Dual LFO for stereo movement
  kLfoL = oscili:k(0.3, 0.17) + 0.7
  kLfoR = oscili:k(0.3, 0.23) + 0.7
  
  ; C=1, M=2 (warmth foundation)
  kIndex1 = 0.9
  aMod1 = oscili(kIndex1 * iFreq, iFreq * 2)
  aCar1 = oscili(0.28, iFreq * 1 + aMod1)
  
  ; C=5, M=8
  kIndex2 = 0.7 * kLfoL
  aMod2 = oscili(kIndex2 * iFreq, iFreq * 8)
  aCar2 = oscili(0.18, iFreq * 5 + aMod2)
  
  ; C=8, M=13
  kIndex3 = 0.5 * kLfoR
  aMod3 = oscili(kIndex3 * iFreq, iFreq * 13)
  aCar3 = oscili(0.14, iFreq * 8 + aMod3)
  
  ; C=13, M=21 (shimmer)
  kIndex4 = 0.35 * kLfoL
  aMod4 = oscili(kIndex4 * iFreq, iFreq * 21)
  aCar4 = oscili(0.1, iFreq * 13 + aMod4)
  
  aMixL = (aCar1 + aCar2 * 1.1 + aCar3 * 0.9 + aCar4) * kEnv * 0.38
  aMixR = (aCar1 + aCar2 * 0.9 + aCar3 * 1.1 + aCar4) * kEnv * 0.38
  
  ; Send to reverb
  gaRvbL += aMixL * 0.4
  gaRvbR += aMixR * 0.4
  
  out(aMixL, aMixR)
endin

instr 99 ; Reverb
  aRvbL, aRvbR reverbsc gaRvbL, gaRvbR, 0.88, 8000
  out(aRvbL * 0.5, aRvbR * 0.5)
  clear gaRvbL, gaRvbR
endin
</CsInstruments>
<CsScore>
i 99 0 12
i 1 0 10
e
</CsScore>
</CsoundSynthesizer>
