import pandas as pd
from sqlalchemy import create_engine

# update this with your actual PostgreSQL password
PASSWORD = "postgres"

engine = create_engine(
    f"postgresql+psycopg2://postgres:{PASSWORD}@localhost:5432/saas_pipeline"
)

file_path = r"A:\SAAS_Project\data\raw\ravenstack_accounts.csv"

df = pd.read_csv(file_path)

df.to_sql("raw_accounts", engine, if_exists="append", index=False)

print(f"Loaded {len(df)} rows into raw_accounts")