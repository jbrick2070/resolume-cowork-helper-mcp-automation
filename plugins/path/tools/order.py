"""Puts the shaders of every pack in the order of a set. New ones that are not in the list go to the end of their pack."""
import os,re
P=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"+"src/PathModel.cpp"
ORDER={
"TV":"Magnet, Sinogram, Paper Birds, Electron Eye, Video Wall, Counterfield, Antiquity on Air, Eye To Eye, Composite, Satellites, Thousand Windows, Talking Head, Hold the Echo, Wipe, Head Drum, Third Yoke, Signal Loom, X-Ray Hand, Genlock, Color Under, Two Eyes, Lens, Seven Inputs, Degauss, Eight Windows, Feedback, Video Tape, Channels",
"Sound":"Strobe Platter, Timecode, Afterglow, String Garden, Needle, Side B, Patch Bay, Ripe Microphone, Wax Cylinder, Optical Sound, Piano Teeth, Record Cutter, Four Formats",
"Circuit":"Electron Gun, Switchboard, Oscillator, Colorizer, Core Memory, Summing Amp, Wavefolder, Transistor Ladder, Schematic, Ladder Filter",
"Machine":"Cantilever, Thirty-Two Lines, Iron Interlace, Flip Sign, Reed Wheel, Robot Hand, Shadow Walker, Loose Tape, Robot Arms",
"Stage":"Theatre, Night Room, Puppet, House Party, Moving Walkway, Behind The Curtain, Water Screen, Event Score, Dance Steps",
"Paper":"Low Water, Electron Brush, Marbled Ink, Letterpress, Silver Bath, Brush Stroke, Spin, Rollers, Cut Landscape",
"World":"The Night Watch, Borrowed Sky, Three Departures, Night Side, Umbrella, Tower Bay, Solar Eclipse, Weather Map, Satellite Relay, Aqueduct, Shoals",
"Space":"Regolith, Nine Eyes, Burnt Sienna, Hot Junction, Three Scars, Seven Roots, Five Ears, Featherweight, Tiger Stripes, Switchback, Keeler Cut, Narrow Gate, The Far Shore",
"Time":"Long Shadow, Water Clock, Stone Calendar, Under The Tree, A Year Of Sun, Song Sand, Scratched Film, Missing Frames, Radar Echo, Dreamed Hands, Countdown Clock",
"Life":"Comb Jelly, Gilded Loss, Nerve, Hawk Moth, Squid Skin, Walking Motor, Spiral Aloe, Blood Hunt, Water Sense, First Tide, Leaf Pores, Wing Scales, Heart, Manta Rays, Breathing Tree, Cell Sorting, Night Flower, Family Tree, Koi Tanks, Mycelium, Living Crystal, Coral, Leaf Vein, Labyrinth, Spores",
"Matter":"Aftercurrent, Leaded Glass, Magma, Incense, Seahorse, Torn Cloth, Wavefront, Coral Lace, Quicksilver, Courtyard, Borrowed Gravity, Ripple Yard, Filament, Slate, Honeycomb, Marbled Paper, Deep Zoom, Dendrite, Current",
"Countdown":"Sky Lanterns, Mirror Ball, Midnight Tubes, Sixty Stones, Last Glass, Long Fuse",
}
t=open(P,encoding="utf-8",newline="").read(); i=t.index("struct Backdrop"); j=t.index("struct Scene"); b=t[i:j]
rows=re.findall(r'^		\{ "\w+", "[^"]+", \d.*\n',b,re.M); key=lambda r:re.match(r'		\{ "(\w+)", "([^"]+)"',r).groups()
have={key(r):r for r in rows}; assert len(have)==len(rows)
out=[]
for p,l in ORDER.items():
    names=l.split(", "); miss=[n for n in names if (p,n) not in have]; assert not miss,(p,miss)
    more=[k[1] for k in have if k[0]==p and k[1] not in names]
    if more: print("not in the list yet:",p,more)
    out+=[have[p,n] for n in names+more]
assert sorted(out)==sorted(rows),(len(out),len(rows))
a=b.index(rows[0]); e=b.index(rows[-1])+len(rows[-1]); assert b[a:e]=="".join(rows)
open(P,"w",encoding="utf-8",newline="").write(t[:i]+b[:a]+"".join(out)+b[e:]+t[j:]); print(len(out),"in order")
