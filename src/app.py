import json
import boto3
import os
from datetime import datetime

# Ініціалізація клієнтів AWS
dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")
polly = boto3.client("polly")

# Константи з перемінних оточення
TABLE_NAME = os.environ.get("TABLE_NAME")
BUCKET_NAME = os.environ.get("REPORTS_BUCKET")

def handler(event, context):
    # --- ДЕБАГ: Виводимо весь event у логи CloudWatch ---
    # Це дозволить побачити повну структуру запиту, якщо щось піде не так
    print("DEBUG: Full event received:", json.dumps(event))
    
    # Спробуємо дістати шлях різними способами (v1 та v2 API Gateway)
    raw_path = event.get('rawPath') or event.get('path') or ""
    path = raw_path.lower().strip('/') # прибираємо слеші та робимо маленькими літерами
    
    print(f"DEBUG: Extracted path: '{path}'")

    try:
        # --- 1. ПЕРЕВІРКА НА АУДІО-ЗАПИТ ---
        # Перевіряємо, чи містить шлях слово 'audio'
        if "audio" in path:
            print("DEBUG: Routing to AUDIO generation")
            
            # Назва файлу звіту за поточний тиждень
            week_suffix = datetime.now().strftime('%Y-%W')
            report_key = f"weekly-report-{week_suffix}.json"
            audio_key = f"weekly-report-{week_suffix}.mp3"

            # Спробуємо прочитати існуючий JSON-звіт
            try:
                response_s3 = s3.get_object(Bucket=BUCKET_NAME, Key=report_key)
                report_data = json.loads(response_s3['Body'].read().decode('utf-8'))
            except s3.exceptions.NoSuchKey:
                return {
                    "statusCode": 404,
                    "body": json.dumps({
                        "error": "JSON report not found",
                        "message": f"Please run the latest report first to create {report_key}"
                    })
                }

            # Текст, який буде озвучувати Polly
            text_to_speak = (
                f"Hello! This is your weekly report for {report_data.get('report_date', 'this week')}. "
                f"We found {report_data.get('total_records', 0)} records in the database."
            )

            print(f"DEBUG: Synthesizing speech for text: {text_to_speak}")

            # Виклик Amazon Polly
            response_polly = polly.synthesize_speech(
                Text=text_to_speak,
                OutputFormat='mp3',
                VoiceId='Joanna'
            )

            # Завантаження MP3 у бакет
            s3.put_object(
                Bucket=BUCKET_NAME,
                Key=audio_key,
                Body=response_polly['AudioStream'].read(),
                ContentType='audio/mpeg'
            )

            return {
                "statusCode": 200,
                "body": json.dumps({
                    "status": "Audio report generated successfully!",
                    "endpoint_called": raw_path,
                    "file_name": audio_key,
                    "text_narrated": text_to_speak
                })
            }

        # --- 2. ЛОГІКА ЗА ЗАМОВЧУВАННЯМ (ЗВИЧАЙНИЙ ЗВІТ) ---
        else:
            print("DEBUG: Routing to STANDARD report generation")
            
            table = dynamodb.Table(TABLE_NAME)
            items = table.scan().get('Items', [])

            report = {
                "report_date": datetime.now().isoformat(),
                "total_records": len(items),
                "items": items
            }

            file_name = f"weekly-report-{datetime.now().strftime('%Y-%W')}.json"
            
            # Зберігаємо JSON
            s3.put_object(
                Bucket=BUCKET_NAME, 
                Key=file_name, 
                Body=json.dumps(report, indent=4),
                ContentType='application/json'
            )

            return {
                "statusCode": 200,
                "body": json.dumps({
                    "status": "Standard JSON report saved successfully",
                    "endpoint_called": raw_path,
                    "file": file_name,
                    "records_count": len(items)
                })
            }

    except Exception as e:
        print(f"ERROR: Something went wrong: {str(e)}")
        return {
            "statusCode": 500,
            "body": json.dumps({"error": str(e), "path_attempted": raw_path})
        }