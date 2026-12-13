import { Config } from '@remotion/cli/config';

// Rendu : JPEG haute qualité pour les images intermédiaires, H.264 en sortie.
Config.setVideoImageFormat('jpeg');
Config.setJpegQuality(95);
Config.setPixelFormat('yuv420p');
Config.setCodec('h264');
Config.setCrf(18);
Config.setConcurrency(6);
