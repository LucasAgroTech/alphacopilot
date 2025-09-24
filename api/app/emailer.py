import os, boto3

AWS_REGION = os.environ["AWS_REGION"]
SES_SENDER = os.environ["SES_SENDER"]
ses = boto3.client("ses", region_name=AWS_REGION)

def send_email(to: str, subject: str, html: str, text: str = None):
    return ses.send_email(
        Source=SES_SENDER,
        Destination={"ToAddresses": [to]},
        Message={
            "Subject": {"Data": subject, "Charset": "UTF-8"},
            "Body": {
                "Text": {"Data": text or "", "Charset": "UTF-8"},
                "Html": {"Data": html, "Charset": "UTF-8"}
            }
        }
    )
