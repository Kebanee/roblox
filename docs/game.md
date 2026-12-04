# Speldesign – fiskespel

## Idé

Ett fiskespel med flera zoner. Du fiskar och får mynt och poäng efter vad du fångar. Senare zoner har bättre och mer värdefulla fiskar. Med mynten köper du kistor som rullar fram spön och beten, ungefär som när man öppnar en låda i CS.

## Kärnloop

1. Utrusta spöet (verktyget i hotbaren) och klicka för att kasta.
2. Betet sjunker, och en vy under vattnet öppnas med ett stim fiskar.
3. Styr betet till en fisk och håll kvar tills den nappar.
4. Epic och sällsyntare fiskar vevas in i ett minispel.
5. Fisken fångas: du får **mynt** (att spendera) och lika många **poäng** (sparas, syns på topplistan).
6. Köp kistor och nya zoner för mynten, fiska bättre, och återföds när du nått Avgrunden.

## Ett kast

- Spöet svingas och flötet flyger ut i en båge med en lina till spötoppen. Det plaskar när det landar.
- Linan sjunker (se Djup). Sedan öppnas **undervattensvyn**: vattnet mörknar ju djupare linan går, ljusstrålar faller från ytan, tång vajar och bubblor stiger.
- **Stimmet:** servern slumpar fem fiskar (`SchoolSize`) med spelarens tur och linans djup. Bara raritetens färg syns, inte vilken art det är. Är en boss i zonen simmar den också med.
- **Kroken:** betet följer musen eller fingret, med en fart som beror på spöet. Håll betet på en fisk tills mätaren under den är full. Sällsyntare fiskar är större, lyser i sin färg, simmar snabbare, tar längre tid att kroka och simmar undan betet. Ingen fisk är snabbare än 85 % av betet, så alla går att fånga.
- Du har 12 sekunder (`SchoolSeconds`) på dig. Sedan simmar fiskarna iväg och kastet är över.
- Common och Rare landar direkt. Epic och sällsyntare (`ReelFromTier`) och bossar måste vevas in.
- **Vevning:** en fisk rör sig fram och tillbaka på en stapel. Håll inne (mus, finger eller mellanslag) för att flytta det gröna fältet åt höger. Släpper du glider det tillbaka. Så länge fisken är i fältet fylls en mätare, annars töms den. Full mätare: fisken är din. Tom: den slet sig.
- Sällsyntare fiskar rör sig snabbare och oftare. Snabbare spön ger ett bredare grönt fält. Allt går att ställa in under `Reel…` i Config.
- Med Autofiske hoppas undervattensvyn och vevningen över. En slumpad fisk ur stimmet landar av sig själv.
- Vid fångst hoppar fisken upp ur vattnet till dig, och mynten flyger upp över huvudet.
- Lägger du undan spöet avbryts kastet.

## Raritet

Gäller fiskar, spön och beten.

| Raritet   | Färg          |
|-----------|---------------|
| Common    | grön          |
| Rare      | blå           |
| Epic      | lila          |
| Legendary | orange/guld   |
| Mythical  | röd           |

## Zoner

Varje zon är en egen ö i en sjö omgiven av berg, så man ser aldrig nästa zon. Du kan bara fiska i en zon du har låst upp. Du reser mellan zonerna i zon-menyn.

| Zon           | Pris att låsa upp | Myntmultiplikator |
|---------------|-------------------|-------------------|
| Startsjön     | 0                 | 1×                |
| Korallrevet   | 1 000             | 3×                |
| Vulkanlagunen | 10 000            | 10×               |
| Isfjorden     | 100 000           | 30×               |
| Avgrunden     | 1 000 000         | 100×              |

Varje zon har egna fiskar, en eller två per raritet. En fångad fisk är värd: fiskens grundvärde × zonens multiplikator × betets värdebonus × storlek (0,8–1,5) × myntbonusar (VIP, vänner).

## Djup

- Varje zon har ett maxdjup: Startsjön 50 m, Korallrevet 150 m, Vulkanlagunen 400 m, Isfjorden 800 m, Avgrunden 2 000 m.
- Linan sjunker så djupt som spöet når (högst zonens djup). Det tar upp till 2,5 sekunder extra, och en djupmätare visar hur långt ner kroken är medan vattnet mörknar.
- Sällsyntare fiskar lever djupare: Rare under 20 %, Epic under 40 %, Legendary under 65 % och Mythical under 85 % av zonens djup. Når inte linan dit kan de inte nappa.
- Fiskeindexet visar på vilket djup varje okänd art finns.

## Uppgraderingar

- Varje spö och bete har nivå 1–10, och du uppgraderar i förrådet för mynt.
- Spön: +25 % djup, +20 % kraft, +5 % tur och 3 % snabbare bete per nivå.
- Beten: +4 % tur och +8 % värde per nivå.
- Priset växer 1,7× per nivå och beror på raritet. Allt går att ställa in i Config.

## Bossfiskar

- Var 6:e minut dyker en jättefisk upp i en zon där det finns spelare. Den simmar runt ön med en livsmätare, och en banner högst upp visar namn, liv och tid kvar.
- Så länge bossen är i zonen simmar den med i stimmet under vattnet: stor, mörkröd och märkt BOSS. Krokar du den följer en vevning lika svår som för en Mythical. Skadan är spöets kraft.
- Besegras bossen får alla som träffat den hela belöningen. Annars simmar den iväg efter 4 minuter.
- Bossar: Jättegäddan, Hammarhajen, Magmavalen, Isleviatanen och Avgrundens öga.

## Spön och beten

- **Spö:** *fart* (betet rör sig snabbare under vattnet) och *tur* (fler sällsynta fiskar i stimmet).
- **Bete:** *tur* och *värde* (fler mynt per fisk).
- Tur fungerar så här: varje raritetsnivå väger (1 + tur)^nivå gånger mer. Common är nivå 0.
- Alla börjar med Bambuspöet och utan bete. Utrustade spön och beten kan bytas i förrådet.

## Kistorna

- Det finns två kistor: **Spökistan** (bara spön, 500 mynt) och **Betekistan** (bara beten, 400 mynt). Under testning är båda gratis.
- Oddsen syns i spelet: Common 60 %, Rare 25 %, Epic 10 %, Legendary 4 %, Mythical 1 %.
- Först slumpas raritet, sedan ett föremål av den rariteten i den kistans sort.
- Har du redan föremålet får du mynt tillbaka i stället (dubblettersättning per raritet).
- Rullningen: en remsa med föremål glider förbi och saktar in. Servern avgör vinsten innan remsan visas.
- Kistor köps bara för mynt, inte för Robux.

## Fiskeindex

- Varje art i varje zon har en plats i indexet (knappen **Index**). Okända arter visas som ???.
- Första gången du fångar en art får du 5× dess värde i bonus (`NewFishBonus`).

## Dagligt och uppdrag

- **Daglig belöning:** sju dagar i rad med stigande mynt. Dag 7 ger också 15 minuters turboost. Missar du en dag börjar serien om. Panelen öppnas själv när det finns något att hämta.
- **Dagens uppdrag:** tre stycken (fånga fiskar, fånga Rare eller bättre, tjäna mynt). Byts vid midnatt (UTC).
- Belöningarna och myntuppdragets mål gångras med multiplikatorn för den bästa upplåsta zonen, så de är värda något hela spelet.

## Socialt och events

- **Vänbonus:** +10 % mynt per vän i samma server, max +30 %.
- **Gyllene timmen:** var 20:e minut får alla extra tur i 3 minuter. En banner högst upp räknar ner.
- **Utrop:** Legendary- och Mythical-fångster visas för alla i servern.
- **Topplista:** en tavla vid spawn med de 10 med flest poäng i hela spelet.

## Återfödelse

När Avgrunden är upplåst och du har 5 miljoner mynt kan du återfödas (i zon-menyn). Du förlorar mynt och zoner men behåller spön, beten, index och poäng, och får +50 % mynt för alltid per återfödelse. Hela servern får veta det.

## Koder

Koder skrivs in i Butik. Varje kod kan användas en gång per spelare. Lanseringskoder: `LANSERING` (1 000 mynt) och `FISKEON` (500 mynt + 10 min turboost). Koder läggs till och tas bort i `Codes` i Config.

## Robux

Allt säljs i **Butik**. Inget kan köpas som ger slumpade saker: kistorna köps bara för mynt.

| Sort         | Namn                | Vad det ger                                          |
|--------------|---------------------|------------------------------------------------------|
| Spelpass     | VIP                 | 2× mynt, för alltid                                  |
| Spelpass     | Autofiske           | Kroken sätts själv och spöet kastar om               |
| Spelpass     | Turpass             | +50 % tur, för alltid                                |
| Engångsköp   | Myntpåse/säck/kista | 1 000 / 7 500 / 40 000 mynt × bästa zonens multiplikator |
| Engångsköp   | Turboost            | Dubbel tur i 15 minuter                              |

Principer: allt som säljs syns tydligt med vad det gör och vad det kostar. Ingen falsk brådska, inga belöningar för likes eller favoriter. Engångsköp sparas innan Roblox får kvitto, så inget köp försvinner eller ges dubbelt.

## Nya spelare

Tills första fisken är fångad visar en rad längst ner vad man ska göra: ta fram spöet, gå till kanten, vänta, klicka på !.

## Världen

- Varje zon är ett eget territorium: en rund sjö med en ö i mitten, inringad av två rader berg i zonens tema. Zonerna ligger 1 000 studs isär, och en osynlig vägg bakom bergen hindrar en från att gå ut.
- **Startsjön:** gräsklädda klippor, näckrosor med blommor och vass längs stranden. Gräs och granar på ön.
- **Korallrevet:** låga sandstensklippor, färgglada koraller under ytan och klippöar som sticker upp. Sand och palmer på ön.
- **Vulkanlagunen:** höga basaltberg med sprucken lava på toppen, rök och eld från topparna och glödande lavastenar i vattnet.
- **Isfjorden:** branta snötäckta fjällväggar, isberg och isflak.
- **Avgrunden:** en mörk grotta av skiffer med stora lysande kristaller längs väggarna och i vattnet.
- Vattnets färg, dimman och färgtonen byter när du kommer till en ny zon.
- Varje ö har en brygga med lyktor att fiska från.
- Dag och natt växlar var 12:e minut. Lyktor, lava och kristaller lyser på natten.
- Fiskar hoppar ibland ur vattnet runt ön.
- **Startön:** marknadsstånd för Kistor, Butik och Båtresor (öppnar menyerna), en studsmatta, en lägereld med bänkar, en topplista och Gamle Gösta som ger tips.
- **Skattkistor:** dyker upp på varje ö var 2,5 minut. Den första som öppnar en får 300 mynt × zonens multiplikator, och hela servern får veta det.

## Mobil

Hela gränssnittet skalas efter skärmen (utgår från 1280×720). Betet styrs och vevning görs med fingret, och alla stånd har knappar på skärmen.

## Känsla

- Varje zon har egen dimma och färgton som tonar in när du kommer dit: varm turkos vid revet, röd dis vid vulkanen, vit dimma i fjorden och lila mörker i Avgrunden.
- Kameran skakar när kroken sätts, vid stora fångster och vid bossträffar. Legendary- och Mythical-fångster och bossträffar blixtrar till på skärmen.
- Epic och sällsyntare fångster får snurrande ljusstrålar bakom fångstrutan. Mythical (fångst eller kista) regnar konfetti.
- Mynten du fick flyger upp över huvudet. Bossträffar visar skadan på samma sätt.
- Knappar fjädrar när man trycker. Kistremsan tickar för varje föremål som passerar.

## Ljud

- Ljuden som följer med Roblox används, så inget behöver laddas upp: kast, plask, bubblor, krok, mynt, fanfar, bossträff, misslyckande, studsmatta, knappklick och tick.
- I `Config.Sounds` kan man byta klick-, mynt- och fanfarljud mot ljud från Creator Store, och lägga in musik per zon. Musiken tonar över när man byter zon.


## Grafik

- Alla spön, beten och fiskar är 3D-modeller byggda i koden (`ItemModels`). Inga bilder behöver laddas upp.
- Samma modeller syns roterande i förrådet, kistrullningen, fiskeindexet och fångstrutan, och spöet i handen ser ut som det utrustade spöet.
- Legendary- och Mythical-spön glittrar och lyser i spetsen.
- Ljus: Future-belysning, atmosfär, bloom, solstrålar och lite mer färgmättnad (`default.project.json`).


## Kontroller

- Klicka med spöet för att kasta.
- Under vattnet: styr betet med musen eller fingret.
- Vevning: håll inne musknappen, fingret eller mellanslag.
- Knappar på skärmen: **Daglig**, **Uppdrag**, **Kistor**, **Förråd**, **Zoner**, **Index** och **Butik**.

## Sparning

Mynt, poäng, föremål, utrustning, upplåsta zoner, index, daglig serie, uppdrag, turboost och köpkvitton sparas i DataStore. Spelpass kontrolleras mot Roblox vid varje inloggning. I Studio sparas data bara om *Enable Studio Access to API Services* är påslaget.

## Senare idéer (inte byggt)

- Fler kistor per zon
- Egen musik (platserna finns i `Config.Sounds`)
- Väder
