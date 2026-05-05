from sqlalchemy import create_engine

engine = create_engine(
    "postgresql://postgres:postgres@localhost:5432/saas_pipeline"
)

connection = engine.connect()

print("Connected successfully!")

connection.close()