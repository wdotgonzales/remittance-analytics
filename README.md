# Remittance Analytics

Analysis of a **synthetic** remittance business (senders abroad to the Philippines).
All data is invented; findings are not real market insights.

## Run it (Git Bash on Windows)
    cp .env.example .env
    python -m venv .venv && source .venv/Scripts/activate
    pip install -r requirements.txt
    python generate_data.py
    python clean.py
    docker compose up -d
    docker compose exec -T db psql -U analyst -d remit -f load_raw.sql
