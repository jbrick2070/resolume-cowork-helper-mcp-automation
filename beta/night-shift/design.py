raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")
"""Compile forty botanical studies into a playable Resolume instrument."""
import json
from pathlib import Path
import shaderlib

root=Path(__file__).resolve().parent
lib=json.loads((root/'DICTIONARY.json').read_text(encoding='utf8'))
shaders, errors=shaderlib.load(root)
assert not errors, errors
custom={s['name']:dict(s['params'],Drive=0.) for s in shaders}
bible=dict(pack_name='The Night Shift',comp_name='The Night Shift',
    tagline='A moth drinks from one flower. Another makes seeds.',
    fft_philosophy='Bass moves decks 1, 3 and 5: it opens the flowers a little, widens the wingbeat and spreads the split fruit. Mids feed the scent in deck 2, make the pollen tubes in deck 4 grow faster and move the small wave at upper right. Highs brighten the LIGHT layer in eight scenes. BED, captions, AURA and GRAIN do not follow the music.',
    wildcard_rationale='Use a displaced detail to predict what is coming. Try open anthers over a folded bud or falling seeds over a green ovary.',
    full_centre=True,layer_blends=dict(zip('12345678','Add Add Screen Add Alpha Overlay Add Add'.split())),
    layer_transition_ms=dict(zip('12345678',[710,360,220,145,115,700,450,220])),decks=[])
chapters=[
 ('Vespers','At dusk a Datura flower opens.',
  'Moonlit botanical plates against a backlit leaf. Alternate the side section with the view down the throat.',
  '031c21 0e665a 24c9a0 d4fff0 ffd479',
  'leaf shade|lamina|rib|corolla|anther',
  'Deep teal frames the petals.|Green light filters through the leaf.|Jade catches raised veins.|White petals catch the last light.|Warm pollen interrupts the cool throat.',
  ['From black press BODY 1, the shut bud, then FIGURE 1, its ribs. BODY 5 and FIGURE 5 then turn it into the open flower, seen from the front.',
   'Put FIGURE 7 over BODY 5: the trumpet cut open, laid across the open face.']),
 ('Downwind','Air carries a broken trail to a moth.',
  'False colour in moving air. Follow one concentration band until it reaches the two feelers.',
  '070c32 243a9d 7753ff bcfcff 43baff',
  'night|air|dye|isoline|feeler',
  'Blue black holds faint filaments.|Cobalt streaks reveal even clean air.|Violet separates mixed parcels.|Pale cyan traces equal concentration.|Blue light picks out the antenna.',
  ['Stay on scene 4 for a while: the wind keeps rolling the blue curtain up, and louder mids feed more scent into it.',
   'Leave FIGURE 8, the two feelers, on and change only BODY: 2 gives two steady streams, 5 comes in broken puffs.']),
 ('The Visitor','A hawkmoth turns upwind and takes pollen to a second flower.',
  'Slow motion in warm light from the spotted back to the tip of the proboscis.',
  '210d15 9e4722 ef8437 ffeac4 ffce38',
  'bark|umber|copper|silk|dust',
  'Dark bark separates the gold scales.|Umber anchors the wing texture.|Copper locates the wing margins.|Pale gold follows the thin tongue.|Yellow spots reveal pollen on the head.',
  ['Scene Launch 1, then 2: the moth turns from across the wind into the wind. Fire whole scenes here: in 1, 2, 3 and 7 BODY draws the wings and FIGURE the body.',
   'After scene 6 press UP twice: the moth leaves with pollen and finds a second flower. CLIP STOP 3 then leaves the flower without the moth.']),
 ('Two Fusions','One pollen tube delivers two sperm.',
  'A longitudinal cut through the recipient flower. Pink records the path and moving cream marks living contents.',
  '260623 912456 ff427e ffe8c0 ffa1b9',
  'depth|tissue|tube|nucleus|sac',
  'Plum sinks the intercellular spaces.|Berry stain reveals host cells.|Pink picks out new wall.|Cream distinguishes contents from walls.|Blush outlines the embryo sac.',
  ['Scene Launch 4 starts BODY and FIGURE together: three grains, three tubes. The tubes need about seven seconds to cross the picture.',
   'SOLO 3 (FIGURE alone) on scene 5: two bright sperm ride inside the tube, behind its tip. On scene 8 both fusions glow side by side. SOLO 3 again brings the full picture back.']),
 ('Thorn Apple','The ovary becomes a dry capsule that releases seeds.',
  'Field cuts in olive and straw. Turn the fruit on end and peel back four valves.',
  '181604 68662a b4e533 ffed9e d39d38',
  'earth|wall|spine|husk|coat',
  'Dark soil receives the seeds.|Olive follows the grain of the fruit wall.|Lime shows the young spines.|Straw replaces green as tissue dries.|Ochre catches pits in the seed coat.',
  ['Press BODY 3 and FIGURE 3 together, then BODY 6 and FIGURE 6: the same cut through the fruit, first whole, then split in four.',
   'End on scene 8 and press SOLO 3: only the falling seeds are left.'])]

# Name, caption, two individual plate titles and readings, light cue and meaning.
studies="""Twisted bud|Datura at dusk|Shut trumpet|A slim jade trumpet rocks on its stem. Long folds keep the unopened limb compact.|Wound ribs|Silver follows the twist of the tightly furled corolla as the bud sways.|wave Last daylight|the last light along a folded edge
Neighbours|Buds on one plant|Two ages|Two green profiles of unequal flare sway on the same plant.|Paired folds|White pleats turn at different angles on the older and younger buds.|comb Stem glints|the slight bend of supporting stalks
Pleats|Five lobes unfold|Twist end on|A pinched mint disc turns the folded trumpet towards us. Five spiralling sectors loosen.|Five seams|Five silver seams spiral out from the throat as the fused corolla opens.|curl Turn of cloth|the changing pitch of the pleats
Flaring lip|The tube flares|Flared profile|The lip spreads wider than the pale tube. Its free margin trembles in the air.|Lip in relief|A white contour tracks the flared rim as the organ sways in profile.|wave Rim light|the exposed edge of the lip
Visitor view|A white trumpet|Five points|The open white face turns gently. Five points remain joined by broad expanses of petal.|Pollen star|Gold anthers on five pale filaments surround the throat in the moving face.|arc Throat halo|the distance from the throat to the moving rim
Down the tube|Nectar lies deep|Deep funnel|An enlarged mouth keeps the shaded base of the funnel deep green as the rim shifts.|Inner ribs|A tilted view compresses the white ribs around the shaded nectar reward below.|drop Nectar bead|liquid held at the base of the tube
Anthers|Anthers hold pollen|Window in lip|A pale cutaway removes the near wall and follows the tilt of the trumpet.|Five anthers|Five filaments carry gold pollen sacs that sway with their attachment points.|drop Anther dust|loose grains along the anthers
After sunset|Flowers emit scent|Two mouths|Two open white mouths drift slightly apart. Each is a potential scent source.|Night centres|Twin rings of warm anthers float inside the jade ribs of two nodding flowers.|wind First drift|air taking up volatile molecules
Emission|Scent enters air|Blue rim|Blue dye enters along a five-lobed rim and the wind pulls the scented air to the right.|Rim contours|Ice lines follow equal odour levels as the flower outline stretches.|arc Source edge|the emitting margin before wind unravels it
Two banks|Wind carries scent|Paired sources|Two blue jets begin apart in a floral patch and mix downstream.|Two traces|Pale bands draw out the separate sources before their wakes meet.|wave Twin jets|the two ribbons of scented air
Meander|The plume bends|Swept ribbon|A moving blue source lays a serpentine wake in a crosswind.|Swing lines|Pale level lines trace folds formed as the source sweeps across the flow.|wind Wind shifts|the changing air around the plume
Roll up|Eddies fold it|Dye curtain|A broad vertical sheet rolls into violet lobes as eddies pull in opposite directions.|Fold contours|Cyan lines trapped in the rolls reveal steepening concentration gradients.|curl Vortex eye|rotation within one fold
Intermittent|Puffs leave gaps|Broken stream|A pulsing blue inlet leaves pockets of weak scent between dense violet puffs.|Level islands|Pale islands close around separated puffs as dilution erases faint bridges.|drop Puff lights|intervals of high concentration
Contact|Antennae sample air|Twin strands|Narrow blue strands pass across opposite sides of the sampling field.|First contact|Two segmented blue feelers brighten locally where the folded plume reaches them.|comb Sensor fringe|the fringe of sensory hairs exposed to air
Sensilla|Hairs house sensors|Swept patch|A moving patch of violet air crosses the enlarged antenna in short bursts.|Hair field|Pale hairs on one large shaft catch light as the tracer concentration rises.|comb Hair glints|individual sensory hairs
Signal|A moth detects scent|Odour packets|Two intermittent inlets send blue packets through the sampling site between quieter intervals.|Two feelers|Paired blue shafts carry local glints in time with concentration at each point.|wave Odour pulses|fluctuating sensory input
Casting|Moths cast crosswind|Crosswind wings|A tilted pair of copper wings sweeps across the wind in slow motion on a casting heading.|Banked body|The angled spotted abdomen and curved antennae mark a crosswind heading in amber.|wind Lost plume|the wake of the last scent patch
Upwind|It flies upwind|Driving wings|Both banded wings sweep about the thorax on a new bearing. Gold shows the leading edge.|Upwind head|Bright antennae face the wind. The proboscis curls near the moving head.|comb Airflow|wind along the flight axis
Uncoil|The tongue uncoils|Bank to feed|A foreshortened copper wing rises above the head as the moth rolls into profile.|Open coil|A pale tube straightens from its base while the free end still curls.|curl Last loop|the last curl of the proboscis
Hover|Wingbeats give lift|Nectar trumpet|The warm flower rocks below the moth. Amber links the lip to the edges of the wings.|Suspended|The wing angle changes rapidly while the body holds nearly still and the pale tongue reaches forward.|wave Hover wake|air deflected by beating wings
Drink|Nectar feeds the moth|Nectar depth|A copper section reveals the depth of the moving nectar tube against a straight proboscis.|Long reach|A cream line reaches from the moving head towards the base of the flower.|drop Liquid glint|the pool of nectar under the visitor
Pickup|Pollen sticks to moths|Loaded stamens|Five glowing tips on filaments sway across the visitor's path, exposing pollen.|Dust on fur|A close view picks out gold grains on scales near the moving head.|drop Loose pollen|the point where the moth brushes the anthers
Departure|The moth flies on|Lift off|An oblique spread of copper wings carries the load away on another heading.|Gold passenger|Bright grains move with the tilted head. Paired abdominal marks reveal the change of heading.|wind Lift wake|air stirred as the animal lifts away
Second bloom|Pollen meets a stigma|New mouth|A cutaway exposes the second flower. Its ivory stigma sways against the dusted head.|Second visit|A dusted moth hovers at another mouth. Grains on its moving head can brush the receptive surface.|arc Contact patch|the pollen landing site inside the second flower
Stigma|Pollen on a stigma|Landing cells|Pink columns show rounded surface cells under a grain. Light passes along their wet walls.|Single grain|One sculpted gold-edged grain settles on a papilla. A moving highlight reveals its contents.|drop Wet surface|the hydrated interface where pollen comes to rest
Hydration|Pollen takes up water|Wet papillae|A low line of rose papillae shines beneath a group of grains taking up water.|Swollen coats|Pale-rimmed grains expand slightly with hydration. Luminous contents move inside the coats.|arc Swelling front|successive outlines during water uptake
Germination|A pollen tube emerges|First outgrowth|A pink tube extends from one point on a grain into the receptive surface.|Living tip|A gold grain feeds a line of moving contents into its growing tube.|wave Tip current|the direction of cytoplasmic transport
Style|Tubes enter the style|Three tubes|Three rose walls extend at their tips and retain the widths laid down on earlier beats.|Three grains|Three pale sources send cream flecks along separate paths through the style.|comb Style fibres|elongated tissue surrounding the tubes
Passengers|One tube, two sperm|Tube cutaway|A magnified pink tube bends across the frame. Its walls persist as cytoplasm streams along the shank.|Sperm pair|Two bright bodies travel behind the tip. Fainter beads mark the surrounding cytoplasm.|wave Shank flow|the stream inside the shank
Guidance|A tube nears an ovule|Guided bend|A pink path curves towards the micropyle. New wall records the turn towards the small opening.|Near the gate|The pale pair follows the tip to the narrow gap at the left of the ovule outline.|arc Micropyle|the gap the tube approaches
Delivery|Two sperm released|Entry channel|A pink tube reaches into the exposed end of an enlarged ovule. Contents move to the tip.|Two arrivals|Two pale bodies pass the tube end near the egg apparatus. Local glints mark release.|drop Tip release|delivery at the micropylar end
Double fusion|Double fertilization|Ovule section|Pink outlines enclose the egg and central cell. Flow ends at the entrance to the ovule.|Two nuclei|Two warm halos pulse around separate fusion sites in the egg and central cell.|arc Fusion rings|the two fertilization sites within the ovule
After bloom|The corolla wilts|Spent flower|A crumpled pale tube remains above the small green ovary and moves in loose folds.|Ovule rows|Small pale forms move with the ovary. A transparent view reveals the ovules left inside.|wave Limp folds|shrinking tissue of the spent flower
Fruit set|The ovary grows|Green capsule|A lime wall sways above its stalk. Radial points give the young fruit its outline.|Growing seeds|Paired files of pale seeds enlarge inside the rocking fruit as fertilized ovules develop.|comb Spine light|the defensive points on the young fruit
Cross section|Seeds fill the fruit|Basal cut|A transverse section rocks around the fruit axis. Green partitions divide a basal slice.|Seed chambers|Pale rows follow four sectors in the turning cross section around the central tissue.|arc Wall section|the edge of the cut fruit wall
Long section|Ovules become seeds|Lengthwise cut|A window follows the moving capsule along its pale stalk and internal axis.|Two files|Two cut rows move together. Light on seed outlines separates neighbours along the central support.|comb Placenta|supporting tissue inside the fruit
Ripening|Seed coats darken|Drying spines|The mature shell rocks in profile. Straw replaces green as the wall and spines dry.|Coat study|Two enlarged kidney-shaped seeds turn under grazing light so pits show against the darker coat.|drop Coat pits|hollows in a darkening coat
Seams|A dry capsule splits|Parted top|Four straw sectors part along two crossing lines. A view down the fruit reveals widening seams.|Divided rows|Each quadrant carries its dark seeds outwards as the wall separates in the cutaway.|arc Dry breaks|a broken circumference
Four valves|Four valves open|Open sides|A side cut shows opposite straw valves opening furthest at the free ends above a common base.|Exposed seeds|Dark outlined seeds become visible between separating lips as the capsule sways.|wave Valve margins|the widening space between dry valves
Seed rain|Seeds fall to earth|Empty mouth|A turned capsule hangs above the crop. Pale dry teeth frame the exit for tumbling seeds.|Gravity|Dark pitted seeds separate and accelerate downwards. Straw rims turn with each tumbling seed.|drop Last sparks|the glints of seeds disappearing into soil""".splitlines()

flowers=[(.03,.026,.663,.43,.5),(.23,.28,.543,.57,.5),
 (.43,.22,.454,.78,.5),(.02,.69,.559,.58,.5),
 (.46,.89,.504,.461,.5),(.625,.94,.399,.88,.59),
 (.92,.89,.475,.65,.5),(.73,.96,.552,.59,.51)]
plumes=[(.75,.27),(.91,.44),(.67,.49),(.43,.73),
        (.83,.31),(.68,.7),(.53,.46),(.82,.66)]
poses=[(.05,.655,.02,0,.433,.5),(.06,.518,.067,0,.5,.51),
 (.97,.45,.46,0,.64,.583),(.82,.526,.82,0,.34,.731),
 (.98,.499,1.,0,.415,.561),(.84,.50,.98,.78,.744,.602),
 (.15,.883,.119,.83,.41,.56),(.92,.473,.991,.73,.318,.655)]
visits=[(0.,.855,.513,.192,.184),(.91,.78,.501,.225,.169),
        (.93,.98,.499,.43,.205),(.998,.83,.52,.39,.257)]
fruit=[(.245,.03,0,.459),(.66,.12,0,.533),(.919,.23,0,.473),
       (.946,.45,0,.577),(.82,.92,0,.46),(.887,1.,.39,.539),
       (.952,.98,.87,.49),(.75,1.,.8,.5)]

def plates(d,j):
    stage=round(j/7,5)
    def flower(p,part,dusk=0):
        return ('Vesper',dict(zip('View Open Turn Zoom Offset'.split(),p),
                Part=part,Dusk=dusk,Speed=.325))
    if d==0:
        return [flower(flowers[j],i) for i in range(2)]
    if d==1:
        wind,stir=plumes[j]
        return [('Night Air',dict(Jet=stage,Wind=wind,Stir=stir,Part=i,Speed=.352)) for i in range(2)]
    if d==2:
        m=dict(zip('Bank Bearing Reach Dust Zoom Offset'.split(),poses[j]),Speed=.404)
        if j in (3,4,5,7):
            b=flower(visits[(3,4,5,7).index(j)],int(j>=5),1)
            if j in (4,5,7):
                # Match the flower's anatomical frame to the extended tongue.
                size=(.55+.87*m['Zoom'])/1.15
                origin=(m['Offset']-.5)*1.44-.64*size
                b[1].update(Offset=round(.5+origin/1.3,5),Zoom=round((size-.49)/1.02,5),
                            Turn=round(1.-m['Bearing'],5),Speed=m['Speed'])
            return [b,('Manduca',dict(m,Detail=0))]
        return [('Manduca',dict(m,Detail=i)) for i in (.5,1.)]
    if d==3:
        return [('Inside Style',dict(Stage=stage,Part=i,Speed=.42,
                Bend=[.4,.3,.54,.72,.53,.7,.16,.24][j])) for i in range(2)]
    f=dict(zip('Growth Dry Split Turn'.split(),fruit[j]),Speed=.31)
    return [('Thorn Apple',dict(f,Cut=stage)),('Seed Rain',dict(f,Stage=stage))]


def follow(parameter,band,floor,ceiling,tail=470,gain=7):
    return {parameter:dict(band=band,gain=gain,release=tail,floor=floor,ceiling=ceiling)}

def fx(effect,**params):
    return dict(effect=effect,params=params,fft={})

def place(x,y,scale,angle=0):
    return fx('Transform',**{'Position X':x,'Position Y':y,'Scale':scale,'Rotation Z':angle})

clear='#00000000'
beds=[
 ('Leaf','Green light drifts along a midrib and its branching veins, placing the flower among leaves.'),
 ('Wind','Blue streamlines roll around eddies and reveal moving air even where scent is weak.'),
 ('Scales','Grazing copper light travels across shingled scales and their toothed margins, magnifying the wing.'),
 ('Tissue','Rose walls divide neighbouring cells. Off-centre highlights move through their interiors.'),
 ('Fibre','Ochre bands curve around pits as light rakes the fibrous wall of the fruit.')]
grain=['tiny irregularities of the leaf surface','fine tracer specks in the air',
       'minute ridges of wing scales','uneven staining in a tissue section','fine pits in the drying coat']
# Small marks are located in frame pixels relative to the centre.
marks=[
 [(-203,21,40,-46),(-170,43,52,-28),(0,0,32,0),(322,-68,36,69),(0,0,31,0),(90,0,24,0),(293,-15,27,0),(-42,-75,48,0)],
 [(-630,0,30,0),(-350,0,48,0),(61,-86,51,13),(-131,6,34,0),(128,36,45,0),(370,-209,33,29),(70,-114,29,20),(478,0,38,0)],
 [(-294,85,45,32),(143,0,54,0),(-182,131,27,0),(305,156,43,8),(-530,56,21,0),(-61,-27,23,0),(-187,116,44,21),(40,87,20,0)],
 [(0,60,27,0),(0,-63,29,0),(-50,-9,36,0),(310,14,58,0),(180,-2,48,0),(235,0,19,0),(-12,8,16,0),(-88,0,37,0)],
 [(32,-185,32,81),(96,0,43,0),(0,0,42,0),(0,0,38,83),(23,9,42,0),(0,0,48,0),(18,-83,37,84),(0,44,58,0)]]
def lamp(kind,d,j,colors):
    deep,tone,mid,white,glint=colors
    tint=glint if kind=='drop' else white
    x,y,z,a=marks[d][j]
    effects=[place(x,y,z,a)]
    if kind=='wave':
        src='Sine Wave'
        p={'Waves':1+j%3,'Line Width':.077,'Fuzzyness':.17,'Mirror':j in [1,3,6],
           'Frequency':1.3+.33*d,'Main Speed':1.16,'Modulator':2.1,'Modulation Depth':.44,
           'Amplitude':.22,'Color':tint,'BG Color':clear}
        movement='A rippling thread'
    elif kind=='arc':
        src='Rings'
        p={'Num Rings':2+j%3,'Size':.93,'Spacing':.33,'Line Width':.077,'Style':'Stroke',
           'Gap':72+14*d,'Rotation':-125+28*j,'Rotation Step':39,'Color 1':white,'Color 2':mid}
        effects.insert(0,fx('Wave Warp',Height=.054,Width=.31,Speed=.565))
        movement='Gently bending arcs'
    elif kind=='comb':
        src='Lines'
        p=dict(Amount=7+j,Width=.092,Fuzzyness=.17,Rotation=81-8*d,Color=tint)
        effects.insert(0,fx('Wave Warp',Height=.076,Width=.42,Speed=.6))
        movement='Undulating filaments'
    elif kind=='curl':
        src='Spiral'
        p={'Direction':'Anti-clockwise','Spread Even':2.1,'Detail':1.45,'Speed':.22,
           'Zoom':1.3,'Leafs':[5,2,1][d],'Fuzzyness':.22,'Color':tint,'BG Color':clear}
        movement='A slow spiral'
    elif kind=='wind':
        src='Line Scape'
        p={'Tilt':19,'Direction':j*13,'Speed':.49,'Height':6,'Wobble':.21,
           'Line Width':.53,'Color':tint,'Show Knots':False}
        movement='A drifting line field'
    else:
        src='Metaballs'
        p={'Grid':2+j%4,'Size':.21,'Radius':.24,'Distance':.58,'Speed':.77,
           'Fuzzyness':.12,'Color':tint,'BG Color':clear}
        movement='Small wandering glints'
    effects.append(fx('Bloom',Amount=.23,Threshold=.55,Knee=.19,Size=.16))
    if (d,j) in [(0,4),(0,6),(1,5),(2,5),(3,4),(3,6),(4,5),(4,7)]:
        effects[-1]['fft']=follow('Amount','high',.12,.57,260,10)
    return src,p,effects,movement

def validate(source,params,fft,kind='sources'):
    if source in custom:
        spec={k:['range',0,1] for k in custom[source]}
    else:
        spec=lib[kind][source]
    for key,val in params.items():
        rule=spec[key]
        if rule[0]=='range':
            assert rule[1]<=val<=rule[2],(source,key,val)
        elif rule[0]=='choice':
            assert val in rule[1],(source,key,val)
        elif rule[0]=='color':
            assert val.startswith('#') and len(val)==9
            int(val[1:],16)
        elif rule[0]=='bool':
            assert type(val)==bool
    for k,s in fft.items():
        t=spec[k]
        assert t[0]=='range' and t[1]<=s['floor']<s['ceiling']<=t[2]
        assert 150<=s['release']<=1500 and 3<=s['gain']<=15

def compose(d):
    title,theme,world,hexes,roles,reasons,moments=chapters[d]
    palette=[dict(role=r,hex='#'+h,why=w) for r,h,w in zip(roles.split('|'),hexes.split(),reasons.split('|'))]
    colors=[p['hex']+'ff' for p in palette]
    deep,tone,accent,white,glint=colors
    columns=[s.split('|') for s in studies[8*d:8*d+8]]
    bible['decks'].append(dict(name=title,slug=title.lower().replace(' ','_'),theme=theme,world=world,
        palette=palette,columns=[s[0] for s in columns],text_corpus=[s[1] for s in columns],moments=moments))
    clips=[]
    for j,(scene,line,body,bwhy,fig,fwhy,key,meaning) in enumerate(columns):
        assert len(scene)<=14 and line.isascii() and len(line)<=22
        def put(layer,name,source,params,why,opacity,fft=None,effects=None):
            assert len(name)<=18,(name,len(name))
            validate(source,params,fft or {})
            for e in effects or []:
                validate(e['effect'],e['params'],e['fft'],'effects')
            clips.append(dict(layer=layer,column=j+1,name=name,source=source,params=params,
                fft=fft or {},effects=effects or [],opacity=opacity,why=why))
        label,read=beds[d]
        angle=[.58,.48,.44,.39,.53,.67,.34,.49][j]
        if d==1: angle=.5+.34*(angle-.5)
        bed=dict(Site=d/4,Cut=round(j/7,5),Magnify=[.31,.58,.78,.22,.44,.87,.54,.23][j],
                 Angle=round(angle,4),Speed=[.16,.32,.18,.205,.175][d],Drive=.22)
        put(1,label+' '+str(j+1), 'Ground Glass',bed,read+' This field surrounds '+body.lower()+'.',.94)
        band=['low','mid','low','mid','low'][d]
        tail=[710,490,430,640,790][d]
        for i,(source,params) in enumerate(plates(d,j)):
            params['Drive']=.09
            gain=[7,8,6,9,7][d]
            op=[[.76,.87],[.87,.91],[.96,.99],[.84,.94],[.82,.94]][d][i]
            put(i+2,[body,fig][i],source,params,[bwhy,fwhy][i],op,
                follow('Drive',band,.09,.85,tail,gain))
        kind,name=key.split(' ',1)
        source,p,effects,movement=lamp(kind,d,j,colors)
        color=palette[4 if kind=='drop' else 3]['role']
        put(4,name,source,p,f'{movement} in the {color} colour for {meaning}.',.34,effects=effects)
        cap={'Text':line,'Size':min(.85,round(18/len(line),3)),'Font':'Arial','Style':'Bold',
             'Alignment':'Center','AlignmentVertically':'Center','Position X':0,'Position Y':404,
             'Color':white,'Outline Color':deep,'Outline Width':.103,'Animated':False}
        put(5,'Read '+scene[:13],'Text Animator',cap,
            f'"{line}" stays still below {fig.lower()}. Pale type and a dark outline keep the words clear on moving tissue.',1.)
        put(6,'Wash '+scene[:13],'Gradient',{'Type':['Vertical','Horizontal','Radial','Vertical','Radial'][d],
            'Color 1':tone,'Color 2':accent,'Dither':1.3},
            f'A steady wash from {palette[1]["role"]} to {palette[2]["role"]} keeps {body.lower()} in the same light as the ground during cuts.',.108)
        put(7,'Dust '+scene[:13],'Static',{'Mode':'Grayscale'},
            f'Fine neutral flicker suggests {grain[d]} without changing the hue of {fig.lower()}.',.037)
        scope={'Waves':1,'Line Width':.119,'Fuzzyness':.13,'Mirror':False,'Frequency':2.,
            'Main Speed':1.23,'Modulator':1.,'Modulation Depth':.12,'Amplitude':.054,'Color':white,'BG Color':clear}
        put(8,'Mid trace','Sine Wave',scope,
            f'The small pale wave above {scene.lower()} grows with the mids. Its steady location separates the music meter from anatomy.',
            .70,follow('Amplitude','mid',.054,.42,390,8),[place(728,-408,14)])
    return dict(name=title,clips=sorted(clips,key=lambda c:(c['layer'],c['column'])))

if __name__=='__main__':
    assert len(studies)==40
    decks=[compose(i) for i in range(5)]
    for filename,data in [('bible',bible),('decks',dict(decks=decks))]:
        (root/(filename+'.json')).write_text(json.dumps(data,indent=2)+'\n',encoding='utf8')
    print(sum(bool(c['fft'] or any(e['fft'] for e in c['effects'])) for d in decks for c in d['clips']), 'reactive clips')

