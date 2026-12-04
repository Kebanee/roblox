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

## 3. Sätt tillbaka priserna på kistorna

I `src/shared/Config.luau` är `Chests` gratis för testning. Sätt `price` till 500 och 400.

## 4. Det som påverkar om spelet hittas

Roblox rekommenderar spel som folk stannar länge i, kommer tillbaka till och spelar med vänner. Spelet har dagliga belöningar, uppdrag, index, events och vänbonus för det. Resten görs på Creator Hub:

- **Ikon och miniatyrer:** det första en spelare ser. Visa fisket, färgerna och en Mythical-fisk.
- **Titel och beskrivning:** kort och tydligt, med ord folk söker på (fiske, fisk, fishing).
- **Enkät om innehåll (Maturity & Compliance):** måste fyllas i, annars visas spelet för färre.
- **Uppdateringar:** släpp något nytt regelbundet (zon, event, fisk). Det ger återkommande spelare.
- **Analytics:** följ retention (dag 1 och dag 7) och sessionslängd i Creator Hub, och ändra där spelare slutar.

## 5. Testa innan

- Spela igenom med en ny spelare: får du första fisken inom en minut?
- Testa varje köp i Studio med riktiga id:n.
- Testa med flera spelare (Test → Clients and Servers) för vänbonus och utrop.
