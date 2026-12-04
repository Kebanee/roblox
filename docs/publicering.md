# Inför publicering

Det här måste göras i Roblox Studio och på Creator Hub. Koden kan inte göra det åt dig.

## 1. Publicera platsen

1. Öppna spelet med `.\dev.cmd`.
2. File → Publish to Roblox. Välj namn, beskrivning och genre.
3. Game Settings → Security: slå på **Enable Studio Access to API Services**, så att sparning och topplistan fungerar även när du testar i Studio.

## 2. Skapa spelpass och engångsköp

På create.roblox.com → ditt spel → Monetization:

- **Passes:** skapa VIP, Autofiske och Turpass. Ge varje pass en bild och ett pris.
- **Developer Products:** skapa Liten myntpåse, Myntsäck, Skattkista med mynt och Turboost.
- Kopiera varje id till rätt rad i `src/shared/Products.luau` (`id = 0` → riktiga id:t).

Köp i Studio är testköp och kostar inga Robux.

## 3. Skapa badges

Creator Hub → ditt spel → Associated Items → Badges. Skapa fem: Välkommen, Första Mythical, Alla zoner, Återfödd och Bossjägare. Klistra in id:na under `Badges` i `src/shared/Config.luau`. Att skapa badges kan kosta Robux; spelet fungerar utan dem.

## 4. Det som påverkar om spelet hittas

Roblox rekommenderar spel som folk stannar länge i, kommer tillbaka till och spelar med vänner. Spelet har dagliga belöningar, uppdrag, index, events och vänbonus för det. Resten görs på Creator Hub:

- **Ikon och miniatyrer:** det första en spelare ser. Visa fisket, färgerna och en Mythical-fisk.
- **Titel och beskrivning:** kort och tydligt, med ord folk söker på (fiske, fisk, fishing).
- **Enkät om innehåll (Maturity & Compliance):** måste fyllas i, annars visas spelet för färre.
- **Uppdateringar:** släpp något nytt regelbundet (zon, event, fisk). Det ger återkommande spelare.
- **Analytics:** följ retention (dag 1 och dag 7) och sessionslängd i Creator Hub, och ändra där spelare slutar.

## 5. Lanseringsdagen

- **Koder:** dela `LANSERING` och `FISKEON` där du lägger ut spelet. Byt till nya koder vid varje uppdatering.
- **Analytics → Onboarding funnel:** visar hur många som går med, kastar, fångar, öppnar en kista och låser upp en zon. Där det tappar mest är det du ska fixa först.
- **Ändra siffror utan ny kod:** kistpriser, odds, vevningens svårighet och belöningar ligger i `Config.luau`.
- **Annonser:** Roblox egna annonser (Ads Manager) och sponsrade spel ger de första spelarna. Börja litet och se vad det ger i retention.

## 6. Kända begränsningar

- **Data kan i sällsynta fall skrivas över** om en spelare byter server väldigt snabbt (ingen sessionslåsning). Bör fixas innan spelet växer.
- **Vilken fisk som krokas och vevningen avgörs på klienten.** Servern slumpar stimmet och kontrollerar tiden, men en fuskare kan välja den sällsyntaste fisken och vinna varje vevning. Vanligt i den här sortens spel; kan skärpas senare.
- **Ingen musik, och enkla ljud.** Ljuden är de som följer med Roblox. För musik och bättre klick-, mynt- och fanfarljud: hitta ljud i Creator Store (Toolbox → Audio) och klistra in id:na i `Config.Sounds`.
- **Ikon och miniatyrer saknas** och påverkar mest av allt hur många som klickar på spelet.

## 7. Testa innan

- Spela igenom med en ny spelare: får du första fisken inom en minut? Klarar du vevningen?
- Testa på mobil: Test → Device Emulator i Studio, välj en telefon.
- Testa varje köp i Studio med riktiga id:n.
- Testa med flera spelare (Test → Clients and Servers) för vänbonus och utrop.
