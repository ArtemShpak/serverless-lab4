import json
import boto3
import os
from datetime import datetime

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")

TABLE_NAME = os.environ.get("TABLE_NAME")
BUCKET_NAME = os.environ.get("REPORTS_BUCKET")

def handler(event, context):
    try:
        table = dynamodb.Table(TABLE_NAME)
        items = table.scan().get('Items', [])
        
        report = {
            "report_date": datetime.now().isoformat(),
            "total_records": len(items),
            "items": items
        }
        
        file_name = f"weekly-report-{datetime.now().strftime('%Y-%W')}.json"
        s3.put_object(Bucket=BUCKET_NAME, Key=file_name, Body=json.dumps(report, indent=4))
        
        return {"statusCode": 200, "body": json.dumps({"status": "Report saved", "file": file_name})}
    except Exception as e:
        print(f"Error: {str(e)}")
        return {"statusCode": 500, "body": json.dumps({"error": str(e)})}