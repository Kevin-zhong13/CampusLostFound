import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { PhashUtil } from '../match/PhashUtil';

export class ImageUtil {
  static async pickAndCopy(context: common.UIAbilityContext): Promise<string> {
    try {
      const picker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result: photoAccessHelper.PhotoSelectResult = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (!result.photoUris || result.photoUris.length === 0) {
        return '';
      }
      const sourceUri: string = result.photoUris[0];
      const fileName: string = `item_${Date.now()}.jpg`;
      const destPath: string = `${context.filesDir}/${fileName}`;
      const srcFile: fileIo.File = await fileIo.open(sourceUri, fileIo.OpenMode.READ_ONLY);
      try {
        const destFile: fileIo.File = await fileIo.open(destPath,
          fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
        try {
          await fileIo.copyFile(srcFile.fd, destFile.fd);
        } finally {
          await fileIo.close(destFile);
        }
      } finally {
        await fileIo.close(srcFile);
      }
      return destPath;
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      console.error(`pick image failed: ${err.code} ${err.message}`);
      return '';
    }
  }

  static async computePHash(uri: string): Promise<string> {
    if (!uri) {
      return '';
    }
    let pixelMap: image.PixelMap | null = null;
    let source: image.ImageSource | null = null;
    try {
      source = image.createImageSource(uri);
      pixelMap = await source.createPixelMap({
        desiredSize: { width: 32, height: 32 },
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888
      });
      const buffer: ArrayBuffer = new ArrayBuffer(32 * 32 * 4);
      await pixelMap.readPixelsToBuffer(buffer);
      const bytes: Uint8Array = new Uint8Array(buffer);
      const gray: number[] = [];
      for (let i: number = 0; i < 32 * 32; i++) {
        const r: number = bytes[i * 4];
        const g: number = bytes[i * 4 + 1];
        const b: number = bytes[i * 4 + 2];
        gray.push(0.299 * r + 0.587 * g + 0.114 * b);
      }
      return PhashUtil.phashFromGray(gray, 32);
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      console.error(`phash failed: ${err.code} ${err.message}`);
      return '';
    } finally {
      if (pixelMap !== null) {
        await pixelMap.release();
      }
      if (source !== null) {
        await source.release();
      }
    }
  }
}
