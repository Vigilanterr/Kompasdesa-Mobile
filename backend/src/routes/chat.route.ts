import { Router } from 'express';
import {
  getChats,
  createChat,
  getChatById,
  getMessages,
  sendMessage,
  markAsRead,
} from '../controllers/chat.controller';
import { authMiddleware } from '../middleware/auth.middleware';

const router = Router();

router.use(authMiddleware);

router.get('/', getChats);
router.post('/', createChat);
router.get('/:roomId', getChatById);
router.get('/:roomId/messages', getMessages);
router.post('/:roomId/messages', sendMessage);
router.patch('/:roomId/read', markAsRead);

export default router;
