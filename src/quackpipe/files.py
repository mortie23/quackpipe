import boto3
from botocore.exceptions import ClientError
import pandas as pd
from pandas.testing import assert_frame_equal
from pandas.errors import ParserError
import duckdb
from io import StringIO, BytesIO
from typing import Any, Optional, Tuple
from charset_normalizer import from_bytes
from pathlib import Path
import openpyxl

def sanitize_column_names(
    df: pd.DataFrame,
) -> pd.DataFrame:
    """
    Return a copy of the DataFrame with '.' in column names replaced by '_'.

    Args:
        df: A pandas DataFrame.

    Returns:
        A new DataFrame with sanitized column names.
    """
    new_columns = {col: col.replace(".", "_") for col in df.columns}
    return df.rename(columns=new_columns)

def read_s3_file(
    bucket: str, 
    key: str
) -> str:
    """Reads any file with any encoding from S3 bucket

    Args:
        bucket (str): The name of the S3 bucket
        key (str): The fill path to the file with name

    Raises:
        ValueError: If cannot detect the encoding

    Returns:
        str: The text content of the file
    """
    s3 = boto3.client("s3")
    response = s3.get_object(Bucket=bucket, Key=key)
    byte_content = response["Body"].read()

    # Detect and decode using best match
    detected = from_bytes(byte_content).best()
    if detected is None:
        raise ValueError(f"Could not detect encoding for file: {key}")
    return str(detected)

def load_and_register_csv(
    data_collection: str,
    file_name: str,
    bucket: str,
    table_name: str,
    con: duckdb.DuckDBPyConnection,
    execution_mode: str = "local",
) -> Tuple[bool, str]:
    """
    Load a CSV from either local path or S3 and register it in DuckDB.

    Args:
        source (str): Local file path or S3 key
        table_name (str): DuckDB table name
        con (duckdb.DuckDBPyConnection): DuckDB connection

    Returns:
        Tuple: The status of the attempt to read and register the CSV file
    """
    registered_status = None
    if execution_mode == "local":
        try:
            file_path = Path("data") / data_collection / file_name
            df = pd.read_csv(file_path)
            df = sanitize_column_names(df)
            con.register(table_name, df)
            registered_status = (True, None)
        except FileNotFoundError as e:
            registered_status = (False, f'file not found on disk: {file_name}')
        except ParserError as e:
            registered_status = (False, f'issue parsing csv: {str(e)}: {file_name}')
        except Exception as e:
            registered_status = (False, f'{str(e)}: {file_name}')
    else:
        try:
            key = f"data/{data_collection}/{file_name}"
            content = read_s3_file(
                bucket=bucket,
                key=key,
            )

            df = pd.read_csv(StringIO(content))
            df = sanitize_column_names(df)
            # Add a file row number for tracking later
            df.insert(0, 'Row Number', range(1, len(df) + 1))
            con.register(table_name, df)
            registered_status = (True, None)
        except ClientError as e:
            registered_status = (False, f'file not found on disk: {file_name}')
        except ParserError as e:
            registered_status = (False, f'issue parsing csv: {str(e)}: {file_name}')
        except Exception as e:
            registered_status = (False, f'{str(e)}: {file_name}')
    
    return registered_status


def write_result(
    data_collection: str,
    file_name: str,
    bucket: str,
    results: pd.DataFrame,
    execution_mode: str = "local",
) -> None:
    """
    Write results of query to new file

    Args:
        execution_mode: The environment, either "local" or "cloud".
        data_collection: Prefix for the file name.
        file_name: Base name of the output file.
        bucket: S3 bucket name (required if execution_mode="cloud").
        results: Content to write to the file.
    """
    output_filename = f"{data_collection}-{file_name}"
    
    if execution_mode == "local":
        local_path = Path("results") / output_filename
        local_path.parent.mkdir(parents=True, exist_ok=True)
        results.to_csv(local_path, index=False)
    else:
        if not bucket:
            raise ValueError("bucket must be provided for cloud environment")
        s3 = boto3.client("s3")
        key = f"results/{output_filename}"
        csv_buffer = StringIO()
        results.to_csv(csv_buffer, index=False)
        s3.put_object(Bucket=bucket, Key=key, Body=csv_buffer.getvalue())