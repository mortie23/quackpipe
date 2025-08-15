import boto3
import os
from dotenv import load_dotenv
import pandas as pd
import duckdb
from io import StringIO
from typing import Any
import quackpipe as qp

import importlib

import sys
import os
from dotenv import load_dotenv
from datetime import datetime

import pandas as pd

timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")


def get_job_params(
    required_params: list,
) -> dict:
    """Get job parameters for a AWS Glue job

    Args:
        required_params (list): list of the parameters to get

    Returns:
        dict: a dictionary of the parameters values
    """
    try:
        # If in Glue get from job parameters
        from awsglue.utils import getResolvedOptions

        args = getResolvedOptions(sys.argv, required_params)
    except ModuleNotFoundError:
        # Local fallback using environment variables (populated by .env)
        args = {k: os.getenv(k) for k in required_params}
    return args


# Load .env file into environment
load_dotenv()
execution_mode = os.getenv("execution_mode")

required_params = ["bucket", "data_collections"]
args = get_job_params(required_params)

bucket = args["bucket"]
data_collections_csv = args["data_collections"]
data_collections = data_collections_csv.split(",")
con = duckdb.connect()

# Complete list of files in list of dict to start
files: list[dict] = [
    {"data_collection": "nfl", "file_name": "game.csv", "table_name": "nfl_game"},
    {"data_collection": "nfl", "file_name": "player.csv", "table_name": "nfl_player"},
    {
        "data_collection": "nfl",
        "file_name": "team_lookup.csv",
        "table_name": "nfl_team_lookup",
    },
]

# Loop over files and register to DuckDB database
# Track if reading or access any files has issues in list
file_issues: list = []


def build_duckdb():
    for file in files:
        registered_status, registered_message = qp.files.load_and_register_csv(
            data_collection=file["data_collection"],
            file_name=file["file_name"],
            bucket=bucket,
            table_name=file["table_name"],
            con=con,
            execution_mode=execution_mode,
        )
        if registered_status == False:
            file_issue = {
                "data_collection": file["data_collection"],
                "file_name": file["file_name"],
                "registered_message": registered_message,
            }
            file_issues.append(file_issue)


build_duckdb()

# Sample execution of SQL using DuckDB against data from CSV
df = con.execute(
    """
    with team_name as (
        select 
              tl.TEAM_LONG
            , p.PASSING_YARDS
            , p.RUSHING_YARDS
        from 
            nfl_player p
            left join nfl_team_lookup tl
        on  p.team_id = tl.team_id
    )
    select
          TEAM_LONG
        , sum(PASSING_YARDS) as PASSING_YARDS
        , sum(RUSHING_YARDS) as RUSHING_YARDS
        , sum(RUSHING_YARDS + PASSING_YARDS) as TOTAL_YARDS
    from
        team_name
    group by 
        TEAM_LONG
    order by 
        TOTAL_YARDS desc
"""
).df()

# Call the write_results
qp.files.write_result(
    data_collection="nfl",
    file_name=f"team_yards_summary_{timestamp}.csv",
    bucket=bucket,
    results=df,
    execution_mode=execution_mode,
)
