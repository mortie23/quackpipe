from quackpipe.files import load_and_register_csv
import duckdb


def test_load_and_register_csv():
    con = duckdb.connect()
    load_and_register_csv(
        data_collection="nfl",
        file_name="game.csv",
        bucket="nil",
        table_name="game",
        con=con,
        execution_mode="local",
    )
    df = con.execute("select * from game").df()
    assert df.shape == (266, 5)
