# Speldesign – fiskespel

## Idé

Ett fiskespel med flera zoner. Du fiskar och får mynt och poäng efter vad du fångar. Senare zoner har bättre och mer värdefulla fiskar. Med mynten köper du kistor som rullar fram spön och beten, ungefär som när man öppnar en låda i CS.

## Kärnloop

1. Utrusta spöet (verktyget i hotbaren) och klicka för att kasta.
2. Vänta tills fisken nappar. Hur lång tid det tar beror på spöet.
3. Fisken fångas: du får **mynt** (att spendera) och lika många **poäng** (sparas, syns på topplistan).
4. Köp kistor och nya zoner för mynten, och fiska bättre.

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

Varje zon har egna fiskar, en eller två per raritet. En fångad fisk är värd: fiskens grundvärde × zonens multiplikator × betets värdebonus × storlek (0,8–1,5).

## Spön och beten

- **Spö:** *fart* (kortare väntan på napp) och *tur* (högre chans på sällsynta fiskar).
- **Bete:** *tur* och *värde* (fler mynt per fisk).
- Tur fungerar så här: varje raritetsnivå väger (1 + tur)^nivå gånger mer. Common är nivå 0.
- Alla börjar med Bambuspöet och utan bete. Utrustade spön och beten kan bytas i förrådet.

## Kistan

- Fiskekistan kostar 500 mynt och innehåller både spön och beten.
- Oddsen syns i spelet: Common 60 %, Rare 25 %, Epic 10 %, Legendary 4 %, Mythical 1 %.
- Först slumpas raritet, sedan ett föremål av den rariteten.
- Har du redan föremålet får du mynt tillbaka i stället (dubblettersättning per raritet).
- Rullningen: en remsa med föremål glider förbi och saktar in. Servern avgör vinsten innan remsan visas.
- Kistor köps bara för mynt, inte för Robux.

## Kontroller

- Klicka med spöet för att kasta.
- Knappar på skärmen: **Kista**, **Förråd** och **Zoner**.

## Sparning

Mynt, poäng, föremål, utrustning och upplåsta zoner sparas i DataStore. I Studio sparas data bara om *Enable Studio Access to API Services* är påslaget.

## Senare idéer (inte byggt)

- Ett minispel när fisken nappar
- Fiskeindex/samling
- Fler kistor per zon
- Väder eller event
