# Opdracht 2 - Containerized IT support oplossing

Ik gebruik één `compose.yaml` om osTicket, BookStack, MariaDB en Gatus te starten. osTicket is de helpdesk, BookStack is de kennisbank en Gatus controleert beide apps. Gatus stuurt voor osTicket een uitval- en herstelmelding naar Discord.

## 1. Project ophalen

Gebruik een Linux-host met Docker, Docker Compose, OpenSSL en nano. Als je van GitHub vertrekt, heb je ook Git nodig. Zorg dat poorten 6875, 8081 en 8082 op de Docker-host vrij zijn.

```bash
git clone https://github.com/VanImpeLukas/microservices-opdracht2.git
cd microservices-opdracht2
```

Werk je vanuit de Leho-zip? Pak die uit en open de map waar `compose.yaml` staat.

## 2. Secrets aanmaken

Voer dit **één keer bij een nieuwe installatie** uit in de map met `compose.yaml`. Gebruik bij een volgende opstart dezelfde bestanden, want de databank is met die wachtwoorden ingericht.

```bash
umask 077
mkdir -p .secrets

openssl rand -hex -out .secrets/db_root 32
openssl rand -hex -out .secrets/bookstack_db 32
openssl rand -hex -out .secrets/osticket_db 32
truncate -s 64 .secrets/db_root .secrets/bookstack_db .secrets/osticket_db

openssl rand -hex -out .secrets/osticket_admin 16
openssl rand -hex -out .secrets/osticket_salt 16

printf 'base64:' > .secrets/bookstack_app_key
openssl rand -base64 32 >> .secrets/bookstack_app_key
truncate -s 51 .secrets/bookstack_app_key
```

`umask 077` beperkt de toegang tot de nieuwe bestanden. `truncate` haalt het regeleinde uit de gekozen wachtwoordbestanden en uit de BookStack-sleutel.

Open in Discord je serverinstellingen, ga naar Integraties en Webhooks, maak een webhook en kies het kanaal voor de meldingen. Kopieer de webhook-URL. Open dan:

```bash
nano .secrets/gatus.env
```

Zet deze ene regel in het bestand en vervang `(Discord-webhook-URL)` door je eigen URL:

```dotenv
DISCORD_WEBHOOK_URL=(Discord-webhook-URL)
```

Sla op met **Ctrl+O**, **Enter**, **Ctrl+X**. Bewaar de map `.secrets/` lokaal bij de opstelling en hou die buiten Git en de Leho-zip. [Discord-handleiding](https://support.discord.com/hc/en-us/articles/228383668-Intro-to-Webhooks)

## 3. Opstarten en controleren

```bash
sudo docker compose config --quiet
sudo docker compose up -d
sudo docker compose ps -a
```

Bij de eerste opstart haalt Docker indien nodig de images op. Wacht tot `db` **healthy** is en beide `db-init`-containers **Exited (0)** tonen. BookStack, osTicket en Gatus moeten blijven draaien. osTicket kan vlak na de start nog **health: starting** tonen.

## 4. Apps openen

| App | Rechtstreeks op de Docker-host | Op je eigen pc via de SSH-tunnel hieronder |
| --- | --- | --- |
| BookStack | [localhost:6875](http://localhost:6875) | [localhost:6875](http://localhost:6875) |
| osTicket voor gebruikers | [localhost:8081](http://localhost:8081) | [localhost:18081](http://localhost:18081) |
| osTicket voor medewerkers | [localhost:8081/scp/](http://localhost:8081/scp/) | [localhost:18081/scp/](http://localhost:18081/scp/) |
| Gatus | [localhost:8082](http://localhost:8082) | [localhost:18082](http://localhost:18082) |

Staat Docker op een VM? Open dan op je eigen pc een terminal of PowerShell. Vervang `(gebruiker)` en `(IP-van-VM)` door de gegevens waarmee je normaal via SSH inlogt. Gebruik je een aparte SSH-sleutel, voeg dan je gewone `-i`-optie toe.

```text
ssh -N -L 6875:127.0.0.1:6875 -L 18081:127.0.0.1:8081 -L 18082:127.0.0.1:8082 (gebruiker)@(IP-van-VM)
```

Laat het SSH-venster open en gebruik de laatste kolom in je browser.

### Eerste login

- **BookStack:** log in als `admin@admin.com` met het startwachtwoord `password`. Kies na de eerste login je eigen beheerderswachtwoord. [BookStack-installatie](https://www.bookstackapp.com/docs/admin/installation/)
- **osTicket:** open **`/scp/`**, het agentenpaneel, en log in als `helpdesk-admin@example.com`. Lees het tijdelijke wachtwoord in de projectmap op de Docker-host met het commando hieronder. Gebruik het lokaal om in te loggen en stel een nieuw wachtwoord in zodra osTicket daarom vraagt.
- **Gatus:** open het dashboard. Binnen ongeveer 30 seconden moeten BookStack en osTicket allebei groen staan.

```bash
cat .secrets/osticket_admin
```

Een nieuwe installatie gebruikt eigen volumes. De demoaccounts, het voorbeeldticket en de wiki-inhoud van mijn oorspronkelijke VM zitten in de volumes van die VM.

## 5. Discord testen

Stop osTicket en kijk of het rood wordt in Gatus. Binnen ongeveer 30 seconden verwacht ik een bericht in het Discord-kanaal.

```bash
sudo docker compose stop osticket
```

Start osTicket daarna weer en kijk of Gatus het herstel ook meldt:

```bash
sudo docker compose start osticket
```

## Wat ik getest heb

- Op de originele Debian-VM heb ik testticket **#749503** beantwoord en afgesloten. Als tweede gebruiker heb ik de pdf uit BookStack gedownload. Bij het stoppen en starten van osTicket kwamen de uitval- en herstelmelding aan in Discord.
- Op een tweede Debian-VM heb ik de publieke GitHub-repo gekloond en verse secrets aangemaakt. Voor aparte containers en volumes gebruikte ik daar `sudo docker compose -p microservices-opdracht2-test up -d`. MariaDB werd gezond, beide init-scripts eindigden met code 0, ik kon inloggen in beide apps en Gatus toonde ze allebei groen.

De informationele en procedurele documentatie worden samen met de opstelling ingediend via de Leho-zip.

## Opnieuw starten en bijwerken

Bewaar je bestaande secrets en volumes. Vanuit de projectmap start ik de opstelling opnieuw met:

```bash
sudo docker compose up -d
```

Voor nieuwe projectbestanden uit GitHub gebruik ik eerst:

```bash
git pull
sudo docker compose up -d
```

De Debian-test gebruikte een aparte projectnaam. Voor het beheren van die test voeg ik steeds dezelfde optie toe:

```bash
sudo docker compose -p microservices-opdracht2-test ps -a
sudo docker compose -p microservices-opdracht2-test stop
sudo docker compose -p microservices-opdracht2-test up -d
```

Met `stop` bewaar ik de gegevens. `down --volumes` verwijdert de volumes en hun inhoud.

## Projectbestanden

- `compose.yaml` start de volledige opstelling.
- `scripts/init-bookstack-db.sh` en `scripts/init-osticket-db.sh` maken de databanken en gebruikers aan.
- `scripts/start-osticket.sh` leest de osTicket-secrets en start de container.
- `gatus/config.yaml` bevat de controles en Discord-meldingen.
- `.gitignore` sluit de lokale secrets uit.

De database en de uploads worden in Docker-volumes bewaard. Een verse installatie bevat eigen accounts en data. Voor een verhuizing van bestaande inhoud zijn ook een databaseback-up en de appvolumes nodig.
