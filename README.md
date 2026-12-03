# FMFI DevOps – štartovací balík

Balík obsahuje hotovú webovú aplikáciu, testy, šablónu infraštruktúry a skripty pre pipeline.
Na cvičeniach nepíšete aplikáciu. Píšete pipeline, ktorá ju zostaví, otestuje a nasadí.

## Obsah balíka

| Priečinok / súbor | Čo obsahuje |
|---|---|
| `MyBlazorApp.csproj`, `Program.cs`, `Components/`, `wwwroot/` | Blazor Web App v .NET 10 (Interactive Server) |
| `DatabaseModel/` | Model databázy MySQL (Entity Framework Core) |
| `MyBlazorApp.Tests/` | Testy (xUnit). Sem doplníte vlastný test. |
| `MyBlazorApp.sln` | Riešenie s aplikáciou aj testami |
| `infra/` | Bicep šablóna: resource group, App Service plán F1 a webová aplikácia |
| `scripts/` | Skripty pre pipeline: nasadenie, náhľad zmeny (what-if) a kontrola driftu |
| `helpers/` | Pomôcky na kopírovanie: vzor testu `MyTests.cs` a príkaz pre connection string. Nie sú súčasťou aplikácie. |
| `.gitignore` | Do Gitu nepatria `bin/`, `obj/`, `.vs/` ani súbory `*.user` |

Súbory `azure-pipelines*.yml` v balíku nie sú. Tie napíšete vy podľa zadania.

## Pomôcky v priečinku helpers

- `helpers/MyTests.cs`: vzor testu pre bod 1 zadania. Skopírujte ho do `MyBlazorApp.Tests/BusinessLogic/`,
  spustite `dotnet test MyBlazorApp.sln` a potom zmeňte očakávanú hodnotu, aby ste videli, že test vie zlyhať.
  Na mieste v `helpers/` sa test nespúšťa.
- `helpers/connectionstring.txt`: príkaz na uloženie connection stringu do user secrets.
  Namiesto `<connection string>` vložte hodnotu od vyučujúceho. Súbor s doplnenou hodnotou nikdy necommitnite.

## Lokálne spustenie

Potrebujete .NET SDK 10.

1. Obnovte balíky a spustite testy:
   ```
   dotnet test MyBlazorApp.sln
   ```
2. Spustite aplikáciu:
   ```
   dotnet run --project MyBlazorApp.csproj
   ```
3. Otvorte adresu, ktorú vypíše príkaz (napríklad `http://localhost:5018`).

Stránky Home, Counter a Weather fungujú aj bez databázy. Stránka Transactions potrebuje connection string.

## Connection string k databáze

Connection string dostanete od vyučujúceho. **Nikdy ho nedávajte do Gitu**, ani do `appsettings.json`.

- **Lokálne:** uložte ho do user secrets. Súbor je mimo repozitára.
  ```
  dotnet user-secrets set "ConnectionStrings:Whiyes5o" "<connection string od vyučujúceho>"
  ```
- **V Azure:** uložte ho v Azure DevOps do **Pipelines > Library** ako tajnú premennú (ikona zámku).
  Pipeline ho odovzdá webovej aplikácii ako App Setting `ConnectionStrings__Whiyes5o`. Postup je v zadaní.

## Infraštruktúra a skripty

- V súbore `infra/main.dev.bicepparam` zmeňte `resourceGroupName` a `webAppName` na vlastné hodnoty.
  Názov webovej aplikácie musí byť globálne jedinečný.
- Šablónu overíte lokálne príkazom `az bicep build --file infra/main.bicep`.
- Skript na kontrolu driftu si môžete vyskúšať bez Azure na vzorových dátach:
  ```
  pwsh ./scripts/Test-Drift.ps1 -WhatIfFile ./scripts/samples/whatif-drift.json
  ```
