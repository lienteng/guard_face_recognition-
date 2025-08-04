# Multi-Guard Check-in/out Face Recognition System

A comprehensive Flutter mobile application with Node.js backend for guard attendance management using face recognition technology.

## Features

### 🔐 Face Recognition & Liveness Detection

- Real-time face detection using Google ML Kit
- Face embedding generation with FaceNet model
- Basic liveness detection through eye blink analysis
- Cosine similarity matching for face verification

### 👥 Multi-Guard Support

- One device supports multiple guards
- Device-locked registration system
- Guard selection interface
- Individual face profiles per guard

### 📱 MVVM Architecture

- **Models**: Guard, Attendance, FaceDetectionResult
- **Views**: Guard Selection, Camera, Registration screens
- **ViewModels**: Business logic and state management
- **Repository**: Data access abstraction

### 🔧 Backend API

- RESTful API with Express.js
- MySQL database for data persistence
- Face embedding comparison
- Attendance logging and retrieval

## Tech Stack

| Component          | Technology                | Cost    |
| ------------------ | ------------------------- | ------- |
| Face Detection     | Google ML Kit             | ✅ Free |
| Face Embedding     | TensorFlow Lite + FaceNet | ✅ Free |
| Liveness Detection | Facial Landmarks          | ✅ Free |
| Device Locking     | device_info_plus          | ✅ Free |
| Backend            | Node.js + Express         | ✅ Free |
| Database           | MySQL                     | ✅ Free |

## Installation

### Backend Setup

1. Navigate to server directory:
   \`\`\`bash
   cd server
   npm install
   \`\`\`

2. Configure environment:
   \`\`\`bash
   cp .env.example .env

# Edit .env with your database credentials

\`\`\`

3. Setup database:
   \`\`\`bash
   mysql -u root -p < scripts/create-database.sql
   mysql -u root -p < scripts/seed-data.sql
   \`\`\`

4. Start server:
   \`\`\`bash
   npm run dev
   \`\`\`

### Flutter App Setup

1. Install dependencies:
   \`\`\`bash
   flutter pub get
   \`\`\`

2. Add FaceNet model:

   - Download FaceNet TensorFlow Lite model
   - Place in `assets/facenet.tflite`

3. Update backend URL in `lib/repositories/guard_repository.dart`

4. Run the app:
   \`\`\`bash
   flutter run
   \`\`\`

## Usage

### Registration Process

1. Admin selects "Register New Guard"
2. Enter Guard ID and Name
3. Position face in camera frame
4. System detects face and checks liveness
5. Generate and store face embedding
6. Guard is registered to the device

### Check-in/out Process

1. Guard selects their ID from the list
2. Position face in camera frame
3. System captures and analyzes face
4. Compare with stored embedding
5. Record attendance if match is successful

## API Endpoints

| Method | Endpoint                     | Description            |
| ------ | ---------------------------- | ---------------------- |
| POST   | `/api/register`              | Register new guard     |
| POST   | `/api/verify-face`           | Verify face embedding  |
| POST   | `/api/attendance`            | Record attendance      |
| GET    | `/api/guards/:device_id`     | Get guards by device   |
| GET    | `/api/attendance/:device_id` | Get attendance records |

## Database Schema

### Guards Table

- `id`: Primary key
- `guard_id`: Guard identifier
- `name`: Guard full name
- `device_id`: Device identifier
- `embedding`: Face embedding (JSON)
- `created_at`: Registration timestamp

### Attendance Table

- `id`: Primary key
- `guard_id`: Guard identifier
- `device_id`: Device identifier
- `timestamp`: Check-in/out time
- `action`: 'in' or 'out'

## Security Features

- Device-locked registration
- Face embedding encryption
- Liveness detection to prevent spoofing
- Cosine similarity threshold validation
- Input validation and sanitization

## Configuration

### Face Recognition Settings

- Similarity threshold: 0.7 (adjustable)
- FaceNet model: 128-dimensional embeddings
- Liveness threshold: Eye open probability > 0.5

### Performance Optimization

- Connection pooling for database
- Efficient embedding storage as JSON
- Indexed database queries
- Image preprocessing optimization

## Troubleshooting

### Common Issues

1. **Camera not working**: Check permissions in AndroidManifest.xml/Info.plist
2. **Face detection fails**: Ensure good lighting and face positioning
3. **Database connection error**: Verify MySQL credentials and connection
4. **Model loading error**: Check FaceNet model file path and format

### Debug Mode

Enable debug logging in the app for detailed error information.

## Contributing

1. Fork the repository
2. Create feature branch
3. Implement changes with tests
4. Submit pull request

## License

MIT License - see LICENSE file for details.
