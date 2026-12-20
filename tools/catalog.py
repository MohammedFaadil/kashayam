# -*- coding: utf-8 -*-
"""Curated canonical herb list. One line per herb:
id | English name | botanical | parts | categories | hi | ta | te | kn | also known as | traditional use (traditional only, not proof)
Blank regional name = not confidently known -> app falls back to English.
"""

HERBS = r"""
moringa|Moringa|Moringa oleifera|leaf,flower,fruit,seed|general,immunity,heart,bpchol,joint,skin,women,men,eye,sugar,liver,greens|सहजन|முருங்கை|మునగ|ನುಗ್ಗೆ|Drumstick leaves, Murungai, Murungai Keerai|Leaves, pods and flowers are cooked as everyday food; the leaf is traditionally regarded as nourishing.
tulsi|Tulsi|Ocimum tenuiflorum|leaf,seed,flower|general,immunity,stress,respiratory|तुलसी|துளசி|తులసి|ತುಳಸಿ|Holy basil, Tulasi|Leaf infusions are traditionally taken during seasonal coughs and colds.
amla|Amla|Phyllanthus emblica|fruit|general,immunity,heart,bpchol,skin,women,men,kidney,eye,sugar,liver,fruits|आंवला|நெல்லிக்காய்|ఉసిరి|ನೆಲ್ಲಿಕಾಯಿ|Indian gooseberry, Nellikai, Amalaki|Eaten fresh, dried or preserved; a classical ingredient of Triphala.
curryleaf|Curry Leaf|Murraya koenigii|leaf|general,skin,eye,greens,culinary|करी पत्ता|கறிவேப்பிலை|కరివేపాకు|ಕರಿಬೇವು|Karuveppilai|A daily cooking leaf; traditionally associated with digestion and hair care.
ginger|Ginger|Zingiber officinale|root|general,immunity,digestive,heart,joint,respiratory,women,men,liver,roots,culinary|अदरक|இஞ்சி|అల్లం|ಶುಂಠಿ|Inji, Dry ginger, Sukku|Fresh and dry ginger are used in food and decoctions for digestion and colds.
turmeric|Turmeric|Curcuma longa|root|general,immunity,digestive,heart,bpchol,joint,respiratory,sugar,liver,roots,seeds|हल्दी|மஞ்சள்|పసుపు|ಅರಿಶಿನ|Manjal, Haldi|A kitchen spice also used in traditional home preparations.
lemongrass|Lemongrass|Cymbopogon citratus|leaf,stem|general,stress,culinary||||||Leaves are brewed as a fragrant tea.
hibiscus|Hibiscus|Hibiscus rosa-sinensis|flower,leaf|general,heart,bpchol,skin,flowers|गुड़हल|செம்பருத்தி|మందారం|ದಾಸವಾಳ|Sembaruthi, Shoe flower|Flowers and leaves are traditionally used in hair care and drinks.
coriander|Coriander|Coriandrum sativum|leaf,seed|general,digestive,heart,bpchol,kidney,culinary,seeds,greens|धनिया|கொத்தமல்லி|కొత్తిమీర|ಕೊತ್ತಂಬರಿ|Kothamalli, Dhaniya|Leaf and seed are common foods; the seed is soaked or boiled in traditional drinks.
mint|Mint|Mentha spicata|leaf|general,digestive,greens,culinary|पुदीना|புதினா|పుదీనా|ಪುದೀನ|Pudhina, Spearmint|Used in food and drinks, traditionally for freshness and digestion.
blackpepper|Black Pepper|Piper nigrum|fruit,seed|general,digestive,respiratory,seeds,culinary|काली मिर्च|மிளகு|మిరియాలు|ಕರಿಮೆಣಸು|Milagu, White pepper|A spice used in rasam and traditional cold remedies.
longpepper|Long Pepper|Piper longum|fruit,root|general,digestive,respiratory,seeds|पिप्पली|திப்பிலி|పిప్పలి|ಹಿಪ್ಪಲಿ|Thippili, Pippali|A classical spice in traditional respiratory and digestive formulations.
cardamom|Cardamom|Elettaria cardamomum|fruit,seed|general,digestive,seeds,culinary|इलायची|ஏலக்காய்|యాలకులు|ಏಲಕ್ಕಿ|Elakkai|A flavouring spice, traditionally chewed after meals.
cinnamon|Cinnamon|Cinnamomum verum|bark|general,digestive,heart,bpchol,sugar,seeds,culinary|दालचीनी|பட்டை|దాల్చినచెక్క|ದಾಲ್ಚಿನ್ನಿ|Pattai, Ceylon cinnamon|A warming bark spice used in food and decoctions.
clove|Clove|Syzygium aromaticum|flower|general,digestive,respiratory,seeds,culinary|लौंग|கிராம்பு|లవంగం|ಲವಂಗ|Kirambu|Dried flower bud used as a spice and in traditional mouth and cough remedies.
fennel|Fennel|Foeniculum vulgare|seed|general,digestive,seeds,culinary|सौंफ|பெருஞ்சீரகம்|సోంపు|ಸೋಂಪು|Perunjeeragam, Fennel seeds|Seeds are chewed or infused after meals.
fenugreek|Fenugreek|Trigonella foenum-graecum|seed,leaf|general,digestive,heart,bpchol,joint,skin,women,men,sugar,seeds,greens|मेथी|வெந்தயம்|మెంతులు|ಮೆಂತ್ಯ|Methi, Vendhayam|Seeds and leaves are common foods with many traditional household uses.
betel|Betel Leaf|Piper betle|leaf|general,digestive,respiratory,culinary|पान|வெற்றிலை|తమలపాకు|ವೀಳ್ಯದೆಲೆ|Vetrilai, Paan|The leaf has a long ceremonial and traditional digestive use.
borage|Indian Borage|Coleus amboinicus|leaf|general,digestive,respiratory,culinary,greens||கற்பூரவல்லி||ದೊಡ್ಡಪತ್ರೆ|Karpooravalli, Omavalli|Leaves are a traditional home remedy for coughs and indigestion.
brahmi|Brahmi|Bacopa monnieri|leaf,stem|general,stress,sleep|ब्राह्मी|நீர்பிரம்மி|||Neer Brahmi, Water hyssop|Classically described as a herb for memory and calm.
gotukola|Gotu Kola|Centella asiatica|leaf|stress,sleep,kidney,greens|मंडूकपर्णी|வல்லாரை|సరస్వతి ఆకు|ಒಂದೆಲಗ|Vallarai, Mandukaparni|Eaten as a green and traditionally associated with memory.
neem|Neem|Azadirachta indica|leaf,bark,seed,flower|immunity,skin,sugar|नीम|வேம்பு|వేప|ಬೇವು|Vembu|Widely used externally and in traditional bitter preparations.
giloy|Giloy|Tinospora cordifolia|stem|immunity|गिलोय|சீந்தில் கொடி|తిప్పతీగ|ಅಮೃತಬಳ್ಳಿ|Guduchi, Seenthil Kodi|The stem is a classical Ayurvedic ingredient.
ashwagandha|Ashwagandha|Withania somnifera|root,leaf|immunity,stress,sleep,joint,men,roots|अश्वगंधा|அமுக்கரா|అశ్వగంధ|ಅಶ್ವಗಂಧ|Amukkara, Ashwagandha root|The root is a classical tonic herb in Ayurveda and Siddha.
aloevera|Aloe Vera|Aloe vera|leaf|immunity,skin,women,liver|घृतकुमारी|கற்றாழை|కలబంద|ಲೋಳೆಸರ|Katrazhai, Ghritkumari|The inner gel is used mainly on skin and in traditional preparations.
butterflypea|Butterfly Pea|Clitoria ternatea|flower|immunity,stress,skin,flowers|अपराजिता|சங்கு பூ|శంఖు పువ్వు|ಶಂಖಪುಷ್ಪ|Sangu Poo, Aparajita|The blue flower is brewed as a coloured infusion.
cumin|Cumin|Cuminum cyminum|seed|digestive,kidney,seeds,culinary|जीरा|சீரகம்|జీలకర్ర|ಜೀರಿಗೆ|Seeragam|A daily spice, traditionally boiled in water for digestion.
ajwain|Ajwain|Trachyspermum ammi|seed|digestive,seeds,culinary|अजवाइन|ஓமம்|వాము|ಓಮ|Omam, Carom seeds|Seeds are a household remedy for indigestion and gas.
guava|Guava|Psidium guajava|leaf,fruit|digestive,fruits|अमरूद|கொய்யா|జామ|ಸೀಬೆ|Koyya, Guava leaves|The fruit is eaten; leaf decoctions have a traditional digestive use.
garlic|Garlic|Allium sativum|root|heart,bpchol,men,roots,culinary|लहसुन|பூண்டு|వెల్లుల్లి|ಬೆಳ್ಳುಳ್ಳಿ|Poondu|A food bulb with many traditional uses.
flaxseed|Flaxseed|Linum usitatissimum|seed|heart,bpchol,seeds|अलसी|ஆளி விதை|అవిసె గింజలు|ಅಗಸೆ ಬೀಜ|Aali Vidhai, Linseed|Eaten as a seed and used for oil.
jatamansi|Jatamansi|Nardostachys jatamansi|root|stress,sleep,roots|जटामांसी|சடாமாஞ்சில்|జటామాంసి|ಜಟಾಮಾಂಸಿ|Spikenard, Jatamansi root|A classical aromatic root used for calm. The wild plant is threatened.
shankhpushpi|Shankhpushpi|Convolvulus prostratus|leaf,flower|stress,sleep|शंखपुष्पी||||Different plants are sold under this name|Classically associated with memory and calm.
nutmeg|Nutmeg|Myristica fragrans|seed,fruit|stress,sleep,seeds,culinary|जायफल|ஜாதிக்காய்|జాజికాయ|ಜಾಯಿಕಾಯಿ|Jathikkai, Mace|Used in tiny amounts as a spice; mace is its seed covering.
chamomile|Chamomile|Matricaria chamomilla|flower|stress,sleep,flowers|||||German chamomile|Flower tea is traditionally taken to relax.
mudakkathan|Mudakkathan|Cardiospermum halicacabum|leaf|joint,greens||முடக்கத்தான்|||Balloon vine|Leaves are cooked in dosa and soups, traditionally for joint comfort.
pirandai|Pirandai|Cissus quadrangularis|stem|joint|हड़जोड़|பிரண்டை|నల్లేరు|ಮಂಗರವಳ್ಳಿ|Cissus, Veldt grape, Hadjod|Young stems are cooked; traditionally associated with bones.
sesame|Sesame|Sesamum indicum|seed|joint,women,seeds,culinary|तिल|எள்|నువ్వులు|ಎಳ್ಳು|Ellu|An oil seed and common food.
nirgundi|Nirgundi|Vitex negundo|leaf,seed|joint|निर्गुंडी|நொச்சி|వావిలి|ಲಕ್ಕಿ|Nochi|Leaves are traditionally used mostly externally.
vasaka|Vasaka|Justicia adhatoda|leaf|respiratory|अडूसा|ஆடாதோடை|అడ్డసరం|ಆಡುಸೋಗೆ|Adathodai, Vasa, Malabar nut|A classical Ayurvedic and Siddha leaf for cough.
thoothuvalai|Thoothuvalai|Solanum trilobatum|leaf,fruit|respiratory,greens||தூதுவளை|||Thuthuvalai|Leaves are used in rasam and chutney, traditionally for colds.
licorice|Licorice|Glycyrrhiza glabra|root|respiratory,roots|मुलेठी|அதிமதுரம்|అతిమధురం|ಅತಿಮಧುರ|Athimadhuram, Mulethi, Liquorice|The sweet root is a traditional throat and cough ingredient.
bhringraj|Bhringraj|Eclipta prostrata|leaf|skin,liver,greens|भृंगराज|கரிசலாங்கண்ணி|గుంటగలగర|ಗರುಗ|Karisalankanni|Traditionally used for hair care and as a green.
ponnanganni|Ponnanganni|Alternanthera sessilis|leaf|skin,eye,greens||பொன்னாங்கண்ணி|పొన్నగంటి|ಹೊನಗೊನ್ನೆ|Ponnanganni Keerai|A cooked green, traditionally associated with the eyes.
shatavari|Shatavari|Asparagus racemosus|root|women,roots|शतावरी|தண்ணீர்விட்டான் கிழங்கு|పిల్లితేగ|ಶತಾವರಿ|Shatavari root|A classical Ayurvedic root associated with women's health.
ashoka|Ashoka|Saraca asoca|bark,flower|women|अशोक|அசோகம்|అశోక|ಅಶೋಕ||The bark is used in classical formulations. The tree is threatened in the wild.
agathi|Agathi|Sesbania grandiflora|leaf,flower|women,greens,flowers|अगस्त्य|அகத்தி|అవిసె|ಅಗಸೆ|Agathi flowers|Leaves and flowers are cooked as food.
avarampoo|Avarampoo|Senna auriculata|flower|women,flowers||ஆவாரம் பூ|తంగేడు||Tanner's cassia|Flower infusions are a Siddha-tradition drink.
safedmusli|Safed Musli|Chlorophytum borivilianum|root|men,roots|सफेद मूसली||||White musli|A classical tonic root.
gokshura|Gokshura|Tribulus terrestris|fruit|men|गोखरू|நெருஞ்சில்|పల్లేరు|ನೆಗ್ಗಿಲು|Nerunjil, Gokhru|A classical ingredient in urinary and tonic formulations.
neermulli|Neer Mulli|Hygrophila auriculata|leaf,seed,root|kidney|तालमखाना|நீர்முள்ளி||||Used in Siddha preparations related to urine flow.
punarnava|Punarnava|Boerhavia diffusa|leaf,root|kidney,greens,roots|पुनर्नवा|மூக்கிரட்டை|||Mookirattai, Punarnava root|A classical herb related to urine flow and fluid balance.
sirupeelai|Sirupeelai|Aerva lanata|leaf,flower,root|kidney||சிறுபீளை||||Used in Siddha preparations for urinary complaints.
nannari|Nannari|Hemidesmus indicus|root|kidney,roots|अनंतमूल|நன்னாரி|సుగంధిపాల|ನಾಮದ ಬೇರು|Sariva, Anantmool, Nannari root|The aromatic root flavours a traditional cooling drink.
carrot|Carrot|Daucus carota|root|eye,roots|गाजर|கேரட்|క్యారెట్|ಗಜ್ಜರಿ||A common vegetable.
spinach|Spinach|Spinacia oleracea|leaf|eye,greens|पालक|||||A common leafy vegetable.
gymnema|Gymnema|Gymnema sylvestre|leaf|sugar|गुड़मार|சிறுகுறிஞ்சான்|పొడపత్రి|ಮಧುನಾಶಿನಿ|Sirukurinjan, Gudmar|Traditionally associated with sweet taste and sugar balance.
bittergourd|Bitter Gourd|Momordica charantia|fruit,leaf|sugar,fruits|करेला|பாகற்காய்|కాకరకాయ|ಹಾಗಲಕಾಯಿ|Pavakkai|A common bitter vegetable.
jamun|Jamun|Syzygium cumini|fruit,seed,bark|sugar,fruits|जामुन|நாவல் பழம்|నేరేడు|ನೇರಳೆ|Naval Pazham|The fruit is eaten; the seed is used in traditional powders.
keelanelli|Keelanelli|Phyllanthus amarus|leaf,stem|liver|भुई आंवला|கீழாநெல்லி|నేల ఉసిరి|ನೆಲನೆಲ್ಲಿ|Bhumi amla|A traditional herb used for liver complaints.
pongam|Pongam (Kanuga)|Pongamia pinnata|leaf,seed,bark|general|करंज|புங்கம்|కానుగ|ಹೊಂಗೆ|Kanuga, Pungam, Karanja|Traditional use is mainly external; seed oil is non-edible.
papaya|Papaya|Carica papaya|fruit,leaf,seed|fruits|पपीता|பப்பாளி|బొప్పాయి|ಪಪ್ಪಾಯಿ|Pappali, Papaya leaves|The ripe fruit is food; leaf preparations have folk use.
manathakkali|Manathakkali|Solanum nigrum|leaf,fruit|greens|मकोय|மணத்தக்காளி|కామంచి||Black nightshade|Cooked greens and ripe berries are eaten regionally.
peepal|Peepal|Ficus religiosa|leaf,bark,fruit|general|पीपल|அரசு|రావి|ಅರಳಿ|Sacred fig|Bark and leaf appear in traditional preparations.
thuthi|Thuthi|Abutilon indicum|leaf|greens|कंघी|துத்தி|||Indian mallow|Leaves are used in folk and Siddha preparations.
poduthalai|Poduthalai|Phyla nodiflora|leaf|general||பொடுதலை|||Frog fruit|Used in Siddha home preparations.
thumbai|Thumbai|Leucas aspera|leaf,flower|general||தும்பை|||Common leucas|Used in folk preparations.
vetiver|Vetiver|Chrysopogon zizanioides|root|roots|खस|வெட்டிவேர்|||Vettiver, Vetiver root|Aromatic roots flavour cooling water and drinks.
vetpalai|Vetpalai|Wrightia tinctoria|leaf,bark,seed|general||வெட்பாலை|||Sweet indrajao|Traditional use is mainly external.
kuppaimeni|Kuppaimeni|Acalypha indica|leaf|general||குப்பைமேனி|||Indian nettle|Traditional use is mainly external.
ammanpacharisi|Amman Pacharisi|Euphorbia hirta|leaf,stem|general||அம்மான் பச்சரிசி|||Asthma weed|Used in folk preparations.
roselle|Pulicha Keerai|Hibiscus sabdariffa|leaf,flower|greens||புளிச்சக்கீரை|గోంగూర|ಪುಂಡಿ|Roselle, Gongura|A sour green used in cooking. Local identity should be confirmed.
pasalai|Pasalai Keerai|Basella alba|leaf,stem|greens|पोई|பசலைக்கீரை|బచ్చలి|ಬಸಳೆ|Malabar spinach|A cooked green.
sirukeerai|Siru Keerai|Amaranthus polygonoides|leaf|greens||சிறுகீரை|||Local identity should be confirmed|A cooked amaranth green.
araikeerai|Arai Keerai|Amaranthus dubius|leaf|greens||அரைக்கீரை|||Local identity should be confirmed|A cooked amaranth green.
mulaikeerai|Mulai Keerai|Amaranthus blitum|leaf|greens||முளைக்கீரை|||Local identity should be confirmed|A cooked amaranth green.
arjuna|Arjuna|Terminalia arjuna|bark|general,heart|अर्जुन|மருதமரம்|మద్ది|ಮತ್ತಿ||The bark is a classical Ayurvedic ingredient.
bael|Bael|Aegle marmelos|fruit,leaf,flower|general,digestive,fruits|बेल|வில்வம்|మారేడు|ಬಿಲ್ವ|Bael fruit, Vilvam|The fruit is eaten and used in traditional drinks.
haritaki|Haritaki|Terminalia chebula|fruit|general|हरड़|கடுக்காய்|కరక్కాయ|ಅಳಲೆಕಾಯಿ|Kadukkai, Harad|A classical ingredient of Triphala.
bibhitaki|Bibhitaki|Terminalia bellirica|fruit|general|बहेड़ा|தான்றிக்காய்|తానికాయ|ತಾರೆಕಾಯಿ|Baheda|A classical ingredient of Triphala.
kalmegh|Kalmegh|Andrographis paniculata|leaf,stem|general|कालमेघ|நிலவேம்பு|నేలవేము|ನೆಲಬೇವು|Nilavembu, Andrographis|A very bitter herb used in traditional fever-season preparations.
musta|Musta|Cyperus rotundus|root|general,roots|नागरमोथा|கோரைக்கிழங்கு|తుంగముస్తలు||Nut grass|A classical digestive root.
manjistha|Manjistha|Rubia cordifolia|root|general,roots|मंजिष्ठा|மஞ்சிட்டி|మంజిష్ఠ|ಮಂಜಿಷ್ಠ|Manjistha root|A classical root used in skin-related formulations.
vidanga|Vidanga|Embelia ribes|fruit|general|विडंग|வாய்விடங்கம்|వాయు విడంగాలు|ವಾಯುವಿಳಂಗ|False black pepper|A classical Ayurvedic fruit.
kutki|Kutki|Picrorhiza kurroa|root|general,roots|कुटकी||||Picrorhiza|A classical bitter root. The wild plant is threatened.
guggul|Guggul|Commiphora wightii|stem|general|गुग्गुल|குங்கிலியம்|గుగ్గిలం|ಗುಗ್ಗುಳ|Guggulu|The resin is used in classical formulations. The plant is threatened.
bala|Bala|Sida cordifolia|root,leaf|general|बला||||Country mallow|A classical Ayurvedic herb.
daruharidra|Daruharidra|Berberis aristata|root,stem|general,roots|दारुहल्दी||||Tree turmeric|A classical bitter root and stem.
patha|Patha|Cissampelos pareira|root,leaf|general,roots|पाठा||||Velvet leaf|A classical Ayurvedic herb.
chirata|Chirata|Swertia chirayita|stem,leaf|general|चिरायता||||Chiretta|A classical bitter herb. The wild plant is threatened.
rose|Rose|Rosa × damascena|flower|flowers|गुलाब|ரோஜா|గులాబి|ಗುಲಾಬಿ|Damask rose|Petals flavour foods and drinks.
jasmine|Jasmine|Jasminum sambac|flower|flowers|मोगरा|மல்லிகை|మల్లె|ಮಲ್ಲಿಗೆ|Malligai, Arabian jasmine|A fragrant flower used in teas and rituals.
marigold|Marigold (Calendula)|Calendula officinalis|flower|flowers|||||Pot marigold|Traditionally used mainly on the skin.
lotus|Lotus|Nelumbo nucifera|flower,seed,root|flowers|कमल|தாமரை|తామర|ತಾವರೆ||Seeds and rhizomes are eaten.
bluelotus|Blue Lotus|Nymphaea nouchali|flower|flowers|नीलकमल|நீலோற்பலம்|కలువ||Blue water lily|Used in classical and ceremonial contexts.
lavender|Lavender|Lavandula angustifolia|flower|flowers|||||English lavender|An aromatic flower.
saffron|Saffron|Crocus sativus|flower|flowers,culinary|केसर|குங்குமப்பூ|కుంకుమపువ్వు|ಕೇಸರಿ|Kesar|The stigmas are a costly food spice.
galangal|Galangal|Alpinia galanga|root|roots,culinary|कुलंजन|பேரரத்தை||ರಾಸ್ನ|Greater galangal|An aromatic rhizome used in food and traditional remedies.
chicory|Chicory|Cichorium intybus|root,leaf|roots|कासनी|||||The roasted root is blended with coffee.
valerian|Valerian|Valeriana officinalis|root|roots,sleep|||||Valerian root|Traditionally used for sleep in Europe.
costus|Costus Root|Saussurea costus|root|roots|कूठ|கோஷ்டம்|||Kuth|A classical aromatic root. International trade is strictly regulated.
mustard|Mustard Seed|Brassica juncea|seed,leaf|seeds,culinary|राई|கடுகு|ఆవాలు|ಸಾಸಿವೆ|Kadugu|A cooking seed and oil source.
chia|Chia Seed|Salvia hispanica|seed|seeds|||||Chia|A food seed.
nigella|Nigella Seed|Nigella sativa|seed|seeds,culinary|कलौंजी|கருஞ்சீரகம்|నల్ల జీలకర్ర||Karunjeeragam, Kalonji|A spice seed with traditional uses.
dill|Dill|Anethum graveolens|seed,leaf|seeds,culinary,greens|सोआ|சதகுப்பை||ಸಬ್ಬಸಿಗೆ|Dill seeds|A herb and spice used in cooking.
celery|Celery Seed|Apium graveolens|seed,stem,leaf|seeds,culinary|अजमोद||||Celery|A vegetable and flavouring seed.
poppyseed|Poppy Seed|Papaver somniferum|seed|seeds|खसखस|கசகசா|గసగసాలు|ಗಸಗಸೆ|Khus khus|Food seed. Cultivation of the plant is legally controlled in India.
pomegranate|Pomegranate|Punica granatum|fruit,flower,leaf|fruits|अनार|மாதுளை|దానిమ్మ|ದಾಳಿಂಬೆ|Mathulai|A common fruit.
lemon|Lemon|Citrus limon|fruit|fruits,culinary|नींबू|எலுமிச்சை|నిమ్మ|ನಿಂಬೆ|Elumichai|A common sour fruit.
indianfig|Indian Fig|Opuntia ficus-indica|fruit,stem|fruits|||||Prickly pear. Confirm which fig is meant|The fruit is eaten after removing spines.
garcinia|Garcinia Cambogia|Garcinia gummi-gutta|fruit|fruits||கொடம்புளி||ಉಪ್ಪಾಗೆ|Malabar tamarind, Kudampuli|The dried rind is a souring agent.
kokum|Kokum|Garcinia indica|fruit|fruits|कोकम|||ಮುರುಗಲ||The rind makes a traditional summer drink.
baobab|Baobab|Adansonia digitata|fruit|fruits|||||Gorakh imli|Fruit pulp is eaten.
rosehip|Rosehip|Rosa canina|fruit|fruits|||||Dog rose|The fruit is used in teas.
dates|Dates|Phoenix dactylifera|fruit|fruits|खजूर|பேரீச்சம்பழம்|ఖర్జూరం|ಖರ್ಜೂರ|Date palm|A common fruit.
raisins|Raisins|Vitis vinifera|fruit|fruits|किशमिश|உலர் திராட்சை|ఎండుద్రాక్ష|ಒಣದ್ರಾಕ್ಷಿ|Dried grapes|A common dried fruit.
basil|Sweet Basil|Ocimum basilicum|leaf,seed|culinary,greens|सब्ज़ा|திருநீற்றுப்பச்சிலை|సబ్జా|ಕಾಮಕಸ್ತೂರಿ|Thiruneetru Pachilai, Sabja|A culinary herb; the seeds are used in drinks.
parsley|Parsley|Petroselinum crispum|leaf|culinary||||||A culinary herb.
rosemary|Rosemary|Salvia rosmarinus|leaf|culinary||||||A culinary herb.
thyme|Thyme|Thymus vulgaris|leaf|culinary||||||A culinary herb.
oregano|Oregano|Origanum vulgare|leaf|culinary||||||A culinary herb.
sage|Sage|Salvia officinalis|leaf|culinary||||||A culinary herb.
peppermint|Peppermint|Mentha × piperita|leaf|culinary|विलायती पुदीना|||||A fragrant mint used in tea.
eucalyptus|Eucalyptus|Eucalyptus globulus|leaf|culinary,respiratory|नीलगिरी|தைலமரம்|నీలగిరి|ನೀಲಗಿರಿ|Blue gum|Used for steam and external aromatic purposes.
coleus|Coleus (Forskohlii)|Coleus barbatus|root|general,roots|पाषाणभेदी||||Coleus forskohlii. Confirm which Coleus is meant|A root used in traditional preparations.
"""

# Herbs listed in Part 1 of the brief (product research catalogue) plus PDF candidate Peepal
RESEARCH = """moringa tulsi amla curryleaf ginger turmeric lemongrass hibiscus coriander mint blackpepper longpepper cardamom cinnamon clove fennel fenugreek betel borage brahmi
neem giloy ashwagandha aloevera butterflypea cumin ajwain guava garlic flaxseed gotukola jatamansi shankhpushpi nutmeg chamomile mudakkathan pirandai sesame nirgundi
vasaka thoothuvalai licorice bhringraj ponnanganni shatavari ashoka agathi avarampoo safedmusli gokshura neermulli punarnava sirupeelai nannari carrot spinach gymnema bittergourd jamun
keelanelli pongam papaya manathakkali peepal""".split()

# Research status. Nothing is "approved" by default.
SAFETY_REVIEW = """neem giloy ashwagandha aloevera pongam papaya licorice nutmeg gymnema bittergourd fenugreek garlic cinnamon vasaka nirgundi jatamansi shankhpushpi gokshura safedmusli ashoka
keelanelli manathakkali agathi avarampoo borage thoothuvalai neermulli punarnava sirupeelai pirandai mudakkathan""".split()
NOT_SUITABLE = ["pongam"]

# Never offered in generated plans (toxic / legally controlled / external-use / threatened)
PLAN_EXCLUDE = """pongam neem giloy ashwagandha aloevera papaya nutmeg poppyseed vetpalai kuppaimeni eucalyptus costus nirgundi thumbai ammanpacharisi daruharidra patha bala valerian jatamansi kutki guggul chirata ashoka""".split()

# Specific safety notes. Conservative; each still needs expert review.
SAFETY = {
 "neem": ["Avoid in pregnancy, while breastfeeding and when trying to conceive: animal studies report effects on fertility and pregnancy.",
          "Neem oil taken by mouth has caused serious poisoning, especially in infants and children.",
          "Do not give to children. May lower blood sugar. Seek advice if you take diabetes or immune-suppressing medicines.",
          "Check current Indian regulatory restrictions on the exact plant part before any food use."],
 "giloy": ["Cases of liver injury, some severe, have been reported in people taking Giloy (Tinospora cordifolia).",
           "Stop and see a doctor for yellow eyes or skin, dark urine, unusual tiredness or abdominal pain.",
           "Avoid with liver disease or autoimmune disease unless a doctor advises. Look-alike species cause identification risk.",
           "May affect blood sugar and immune-suppressing medicines. Avoid in pregnancy and breastfeeding."],
 "ashwagandha": ["Avoid in pregnancy and breastfeeding.",
           "Liver injury has been reported. It may affect thyroid hormone levels.",
           "May add to the effect of sedatives and may interact with thyroid, diabetes, blood pressure and immune-suppressing medicines.",
           "Long-term safety is not established. Not for children without medical advice. Some countries restrict its sale."],
 "aloevera": ["Inner leaf gel, latex (yellow sap) and whole-leaf extract are different materials with different risks.",
           "Latex is a strong laxative that can cause cramps and low potassium; kidney harm has been reported with high use.",
           "Non-decolourised whole-leaf extract is classified by IARC as possibly carcinogenic to humans (Group 2B).",
           "Avoid by mouth in pregnancy, breastfeeding and childhood. May interact with diabetes medicines, diuretics and heart medicines."],
 "pongam": ["Seeds and seed oil are considered toxic if swallowed; the oil is non-edible.",
           "Traditional or external use does not show that it is safe to drink.",
           "Not suitable for a Kashayam drink unless a qualified authority establishes safety."],
 "papaya": ["Evidence for papaya leaf is limited. It is not a proven dengue treatment. Dengue needs urgent medical care.",
           "Avoid leaf, seed and unripe-fruit preparations in pregnancy or when trying to conceive.",
           "People with latex allergy may react. Seek advice if you take blood thinners or diabetes medicines."],
 "licorice": ["Regular use can raise blood pressure, cause fluid retention and lower potassium, which can disturb heart rhythm.",
           "Avoid with high blood pressure, heart or kidney disease, and in pregnancy.",
           "Interacts with diuretics, heart medicines and corticosteroids."],
 "nutmeg": ["Larger amounts than used in cooking can cause serious poisoning, including confusion and fast heartbeat.",
           "Do not use medicinal amounts in pregnancy or for children."],
 "fenugreek": ["Medicinal amounts should be avoided in pregnancy.",
           "May lower blood sugar. Take care with diabetes medicines and blood thinners.",
           "Allergy is possible, particularly with peanut or chickpea allergy."],
 "garlic": ["Supplement-like amounts may increase bleeding risk. Tell your doctor before surgery or if you take blood thinners.",
           "Can interact with some medicines, including certain HIV medicines."],
 "cinnamon": ["Cassia cinnamon contains more coumarin than Ceylon cinnamon and large regular amounts may harm the liver.",
           "Take care with diabetes medicines and liver disease."],
 "turmeric": ["Concentrated supplements have been linked to liver injury, especially forms designed for higher absorption.",
           "Take care with gallbladder disease and blood thinners. Food use differs from supplement use."],
 "ginger": ["Larger amounts may cause heartburn or stomach upset. Check with your doctor if you take blood thinners or are pregnant."],
 "gymnema": ["May lower blood sugar. Using it with diabetes medicines can cause dangerously low sugar.", "Liver injury has been reported."],
 "bittergourd": ["May lower blood sugar; risk of low sugar with diabetes medicines.", "Avoid medicinal amounts in pregnancy."],
 "vasaka": ["Avoid in pregnancy: it has traditionally been linked with uterine stimulation."],
 "nirgundi": ["Do not drink preparations without professional advice. Avoid in pregnancy and breastfeeding."],
 "manathakkali": ["Unripe berries and raw plant material of nightshades can be toxic. Correct identification and cooking matter."],
 "agathi": ["Traditionally eaten occasionally, not daily. Avoid medicinal use in pregnancy."],
 "avarampoo": ["It belongs to the senna group. Avoid regular use in pregnancy, bowel disease or with diabetes medicines without advice."],
 "poppyseed": ["Only food-grade seeds are for cooking. The plant and its latex are controlled under Indian narcotics law."],
 "kuppaimeni": ["Do not drink without professional advice. May be harmful for people with G6PD deficiency."],
 "vetpalai": ["Not established as safe to take by mouth."],
 "eucalyptus": ["Eucalyptus oil is poisonous if swallowed, particularly for children."],
 "borage": ["Safety of daily concentrated use is not established."],
 "sage": ["Some sage contains thujone. Avoid medicinal amounts in pregnancy or with seizure disorders."],
 "chamomile": ["Allergy is possible in people sensitive to the daisy family. May interact with blood thinners and sedatives."],
 "valerian": ["May add to the effect of alcohol and sedatives."],
 "hibiscus": ["Avoid medicinal use in pregnancy or when trying to conceive. May add to blood pressure medicines."],
 "gokshura": ["Safety in pregnancy and kidney disease is not established."],
 "shatavari": ["Allergy is possible in people sensitive to asparagus. Pregnancy safety is not established."],
 "costus": ["Threatened species with strictly regulated international trade."],
 "brahmi": ["May cause stomach upset. May interact with sedatives and thyroid medicines."],
 "guggul": ["May cause skin reactions and may interact with thyroid and blood-thinning medicines."],
 "kalmegh": ["Allergic reactions have been reported. Avoid in pregnancy."],
}

# Pages checked at build time; only reachable links are kept.
EXTRA_REFS = {
 "ashwagandha": ["https://www.nccih.nih.gov/health/ashwagandha"],
 "aloevera": ["https://www.nccih.nih.gov/health/aloe-vera"],
 "garlic": ["https://www.nccih.nih.gov/health/garlic"],
 "ginger": ["https://www.nccih.nih.gov/health/ginger"],
 "turmeric": ["https://www.nccih.nih.gov/health/turmeric"],
 "fenugreek": ["https://www.nccih.nih.gov/health/fenugreek"],
 "cinnamon": ["https://www.nccih.nih.gov/health/cinnamon"],
 "licorice": ["https://www.nccih.nih.gov/health/licorice-root"],
 "chamomile": ["https://www.nccih.nih.gov/health/chamomile"],
 "lavender": ["https://www.nccih.nih.gov/health/lavender"],
 "flaxseed": ["https://www.nccih.nih.gov/health/flaxseed-and-flaxseed-oil"],
 "valerian": ["https://www.nccih.nih.gov/health/valerian"],
 "sage": ["https://www.nccih.nih.gov/health/sage"],
 "tulsi": [], "giloy": [], "neem": [],
}

# Wikipedia article title overrides where the botanical name does not resolve well
WIKI = {
 "coleus": "Coleus barbatus", "borage": "Coleus amboinicus", "rose": "Rosa × damascena", "peppermint": "Peppermint",
 "rosemary": "Rosemary", "sirupeelai": "Aerva lanata",
}

def parse():
    out = []
    for line in HERBS.strip().splitlines():
        f = line.split("|")
        if len(f) != 11:
            raise SystemExit("bad line (%d fields): %s" % (len(f), line))
        hid, name, bot, parts, cats, hi, ta, te, kn, aka, trad = f
        out.append(dict(id=hid, name=name, botanical=bot, parts=parts.split(","), categories=cats.split(","),
                        names={k: v for k, v in dict(hi=hi, ta=ta, te=te, kn=kn).items() if v}, aka=aka, traditional=trad))
    return out
