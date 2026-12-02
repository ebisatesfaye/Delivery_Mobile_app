import path from 'path';
import dotenv from 'dotenv';

// Load services/api/.env regardless of whether the process starts from the workspace root or services/api.
dotenv.config({ path: path.resolve(__dirname, '../../.env') });
