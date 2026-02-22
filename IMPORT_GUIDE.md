# Import Guide - Cert Exam Practice App

This guide explains how to import your certification exam questions into the app.

## File Format Requirements

### PDF File (Questions)

Your PDF should contain questions in a structured format. The parser supports several common formats:

**Format 1: Numbered questions with lettered options**
```
1. What is the primary benefit of using AWS Lambda?
A. Automatic scaling
B. Manual server management
C. Fixed pricing
D. Limited runtime

2. Which service provides object storage in AWS?
A. EC2
B. S3
C. RDS
D. DynamoDB
```

**Format 2: "Question N:" format**
```
Question 1: What is the primary benefit of using AWS Lambda?
A) Automatic scaling
B) Manual server management
C) Fixed pricing
D) Limited runtime
```

**Important Notes:**
- Questions must be numbered sequentially (1, 2, 3, ...)
- Options should use letters A-E (supports up to 5 options)
- Options can use A), A., or A: format
- Keep formatting consistent throughout the PDF

### Answer File (CSV, JSON, or TXT)

The answer file maps correct answers and explanations to each question.

#### CSV Format

Create a CSV file with the following columns:
```csv
question_number,correct_answer,explanation
1,A,Lambda automatically scales based on demand without manual intervention
2,B,S3 (Simple Storage Service) provides object storage in AWS
3,C,VPC allows you to create isolated network environments
```

**CSV Rules:**
- First row can be a header (will be auto-detected)
- Question numbers must match PDF order
- Correct answer can be a letter (A-E) or index (0-4)
- Explanation is optional but recommended

#### JSON Format

```json
[
  {
    "questionNumber": 1,
    "correctAnswer": "A",
    "explanation": "Lambda automatically scales based on demand without manual intervention"
  },
  {
    "questionNumber": 2,
    "correctAnswer": "B",
    "explanation": "S3 (Simple Storage Service) provides object storage in AWS"
  }
]
```

**JSON Rules:**
- Must be an array of objects
- Use `questionNumber` or `question_number`
- Use `correctAnswer` or `correct_answer` or `correctAnswerIndex`
- Explanation field is optional

#### TXT Format

Simple text format with one answer per line:

**Format 1: Pipe-separated**
```
1|A|Lambda automatically scales based on demand
2|B|S3 provides object storage in AWS
3|C|VPC creates isolated networks
```

**Format 2: Comma-separated**
```
1,A,Lambda automatically scales based on demand
2,B,S3 provides object storage in AWS
```

**Format 3: Dash-separated**
```
1. A - Lambda automatically scales based on demand
2. B - S3 provides object storage in AWS
```

## Import Process

### Step 1: Prepare Your Files

1. **PDF File**: Ensure your questions are formatted consistently
2. **Answer File**: Create a CSV, JSON, or TXT file with answers
3. **Verify**: Make sure question numbers match between both files

### Step 2: Import in the App

1. Open the app and tap **"Import Questions"** on the home screen
2. Select your **Certification Type** from the dropdown
3. Tap the **PDF card** and select your question PDF file
4. Tap the **Answer File card** and select your answer file (CSV/JSON/TXT)
5. Tap **"Import Questions"** button
6. Wait for the import to complete (progress will be shown)

### Step 3: Verify Import

After import:
- You'll see a success message with the number of questions imported
- Return to home screen to see your certification
- The question count should match your expectation
- Try starting a practice exam to verify questions display correctly

## Troubleshooting

### "No questions found in PDF"
- Check that your PDF has text (not scanned images)
- Verify questions are numbered (1., 2., 3., etc.)
- Ensure consistent formatting throughout

### "Answer mapping failed"
- Verify answer file has the same number of entries as questions
- Check that question numbers match between PDF and answer file
- Ensure answer letters (A-E) or indices (0-4) are valid

### "Parsing error"
- Try a different answer file format (CSV vs JSON vs TXT)
- Check for special characters or encoding issues
- Ensure files are not corrupted

### Questions appear incomplete
- Some questions may not parse if formatting is inconsistent
- Manually review the PDF for formatting issues
- Consider reformatting problematic sections

## Adding More Questions Later

To add more questions to an existing certification:

1. Prepare new PDF and answer files
2. Go to Import screen
3. Select the **same certification type**
4. Import the new files
5. Questions will be added to existing ones (not replaced)

## Deleting Questions

Currently, the app doesn't have a UI for deleting individual questions. To start fresh:

1. Uninstall and reinstall the app, OR
2. Clear app data from Android settings

## Best Practices

✅ **Do:**
- Keep question formatting consistent
- Use clear, numbered questions
- Provide detailed explanations
- Test with a small sample first (10-20 questions)
- Back up your source files

❌ **Don't:**
- Mix different question formats in one PDF
- Use images for questions (text only)
- Skip question numbers
- Use special characters in answers (stick to A-E)

## Example Files

### Sample PDF Content
```
1. What does EC2 stand for in AWS?
A. Elastic Compute Cloud
B. Enhanced Cloud Computing
C. Elastic Container Cloud
D. Enterprise Compute Cloud

2. Which AWS service is used for DNS management?
A. CloudFront
B. Route 53
C. Direct Connect
D. VPC
```

### Sample CSV
```csv
question_number,correct_answer,explanation
1,A,"EC2 stands for Elastic Compute Cloud, providing resizable compute capacity"
2,B,"Route 53 is AWS's DNS web service"
```

## Support

If you encounter issues:
1. Check this guide first
2. Verify your file formats match the examples
3. Try importing a small sample first
4. Check that both files have matching question counts

---

**Happy studying! 📚**
