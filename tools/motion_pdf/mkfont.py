from fontTools.ttLib import TTCollection, newTable
from fontTools import subset
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
text=open('build.py',encoding='utf-8').read()+''.join(chr(i) for i in range(32,127))+'□•·→×—~…0123456789'
for src,out in [('Regular','KR.ttf'),('Bold','KRB.ttf')]:
    f=TTCollection(f'/usr/share/fonts/opentype/noto/NotoSansCJK-{src}.ttc').fonts[1]
    opt=subset.Options(); opt.layout_features=[]; opt.name_IDs=['*']; opt.notdef_outline=True
    s=subset.Subsetter(opt); s.populate(text=text); s.subset(f)
    go=f.getGlyphOrder(); gs=f.getGlyphSet(); glyf={}
    for g in go:
        pen=TTGlyphPen(gs); gs[g].draw(Cu2QuPen(pen,1.0,reverse_direction=True)); glyf[g]=pen.glyph()
    f['glyf']=newTable('glyf'); f['glyf'].glyphOrder=go; f['glyf'].glyphs=glyf
    f['loca']=newTable('loca'); del f['CFF ']
    if 'VORG' in f: del f['VORG']
    m=newTable('maxp'); m.tableVersion=0x00010000
    for k in ['maxZones','maxTwilightPoints','maxStorage','maxFunctionDefs','maxInstructionDefs','maxStackElements','maxSizeOfInstructions','maxComponentElements']: setattr(m,k,0)
    m.maxZones=1; m.numGlyphs=len(go); f['maxp']=m
    f['head'].glyphDataFormat=0; f.sfntVersion='\x00\x01\x00\x00'
    f['post'].formatType=2.0; f['post'].extraNames=[]; f['post'].mapping={}
    f.save(out)
