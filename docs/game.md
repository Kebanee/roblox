# Speldesign – fiskespel

## Idé

Ett fiskespel med flera zoner. Du fiskar och får mynt och poäng efter vad du fångar. Senare zoner har bättre och mer värdefulla fiskar. Med mynten köper du kistor som rullar fram spön och beten, ungefär som när man öppnar en låda i CS.

## Kärnloop

1. Utrusta spöet (verktyget i hotbaren) och klicka för att kasta.
2. Vänta tills fisken nappar. Hur lång tid det tar beror på spöet.
3. Klicka när fisken nappar på riktigt för att sätta kroken.
4. Veva in fisken i minispelet.
5. Fisken fångas: du får **mynt** (att spendera) och lika många **poäng** (sparas, syns på topplistan).
6. Köp kistor och nya zoner för mynten, fiska bättre, och återföds när du nått Avgrunden.

## Ett kast

- Spöet svingas och flötet flyger ut i en båge med en lina till spötoppen. Det plaskar när det landar.
- Medan du väntar guppar flötet. Ibland nafsar en fisk: flötet rycker till och det plaskar lite. Det är inte ett napp.
- När fisken nappar dras flötet ner och ryckar, ett gult **!** syns och det plaskar mer. Du har 1,2 sekunder (`HookWindow`) på dig att klicka.
- Klickar du för tidigt simmar fisken iväg. Klickar du för sent sliter den sig. I båda fallen är kastet över.
- **Vevning:** när kroken sitter avgörs vilken fisk det är, och ett minispel startar. En fisk rör sig fram och tillbaka på en stapel. Håll inne (mus, finger eller mellanslag) för att flytta det gröna fältet åt höger. Släpper du glider det tillbaka. Så länge fisken är i fältet fylls en mätare, annars töms den. Full mätare: fisken är din. Tom: den slet sig.
- Sällsyntare fiskar rör sig snabbare och oftare. Snabbare spön ger ett bredare grönt fält. Allt går att ställa in under `Reel…` i Config.
- Med Autofiske hoppas minispelet över.
- Vid fångst hoppar ett klot i fiskens raritetsfärg upp ur vattnet till dig.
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

Varje zon är en egen ö med vatten runt. Du kan bara fiska i en zon du har låst upp. Du reser mellan zonerna i zon-menyn.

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
- Spön: +25 % djup, +20 % kraft, +5 % tur och 3 % snabbare napp per nivå.
- Beten: +4 % tur och +8 % värde per nivå.
- Priset växer 1,7× per nivå och beror på raritet. Allt går att ställa in i Config.

## Bossfiskar

- Var 6:e minut dyker en jättefisk upp i en zon där det finns spelare. Den simmar runt ön med en livsmätare, och en banner högst upp visar namn, liv och tid kvar.
- Så länge bossen är i zonen träffar varje lyckad vevning den i stället för att ge en fisk. Vevningen är lika svår som för en Mythical. Skadan är spöets kraft.
- Besegras bossen får alla som träffat den hela belöningen. Annars simmar den iväg efter 4 minuter.
- Bossar: Jättegäddan, Hammarhajen, Magmavalen, Isleviatanen och Avgrundens öga.

## Spön och beten

- **Spö:** *fart* (kortare väntan på napp) och *tur* (högre chans på sällsynta fiskar).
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

- Varje ö har ett eget tema: gräs och granar (Startsjön), sand och palmer (Korallrevet), basalt och glödande lavastenar (Vulkanlagunen), snö och snöiga granar (Isfjorden), mörk sten och lysande kristaller (Avgrunden).
- Varje ö har en brygga med lyktor att fiska från.
- Dag och natt växlar var 12:e minut. Lyktor, lava och kristaller lyser på natten.
- Fiskar hoppar ibland ur vattnet runt ön.
- **Startön:** marknadsstånd för Kistor, Butik och Båtresor (öppnar menyerna), en studsmatta, en lägereld med bänkar, en topplista och Gamle Gösta som ger tips.
- **Skattkistor:** dyker upp på varje ö var 2,5 minut. Den första som öppnar en får 300 mynt × zonens multiplikator, och hela servern får veta det.

## Mobil

Hela gränssnittet skalas efter skärmen (utgår från 1280×720). Vevning fungerar med fingret, och alla stånd har knappar på skärmen.

## Känsla

- Varje zon har egen dimma och färgton som tonar in när du kommer dit: varm turkos vid revet, röd dis vid vulkanen, vit dimma i fjorden och lila mörker i Avgrunden.
- Kameran skakar vid napp, vid stora fångster och vid bossträffar. Legendary- och Mythical-fångster och bossträffar blixtrar till på skärmen.

## Grafik

- Alla spön, beten och fiskar är 3D-modeller byggda i koden (`ItemModels`). Inga bilder behöver laddas upp.
- Samma modeller syns roterande i förrådet, kistrullningen, fiskeindexet och fångstrutan, och spöet i handen ser ut som det utrustade spöet.
- Legendary- och Mythical-spön glittrar och lyser i spetsen.
- Ljus: Future-belysning, atmosfär, bloom, solstrålar och lite mer färgmättnad (`default.project.json`).



- Klicka med spöet för att kasta.
- Klicka igen när fisken nappar.
- Knappar på skärmen: **Daglig**, **Uppdrag**, **Kistor**, **Förråd**, **Zoner**, **Index** och **Butik**.

## Sparning

Mynt, poäng, föremål, utrustning, upplåsta zoner, index, daglig serie, uppdrag, turboost och köpkvitton sparas i DataStore. Spelpass kontrolleras mot Roblox vid varje inloggning. I Studio sparas data bara om *Enable Studio Access to API Services* är påslaget.

## Senare idéer (inte byggt)

- Ett minispel för att veva in fisken efter kroken
- Fler kistor per zon
- Rebirth/prestige när Avgrunden är klar
- Fiskmodeller i stället för klot, ljud och musik
- Väder
