import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { isHapticEnabled } from './MotionPrefs';

export function tapFeedback(): void {
  if (!isHapticEnabled()) {
    return;
  }
  try {
    vibrator.startVibration({ type: 'time', duration: 10 }, { id: 0, usage: 'touch' })
      .catch((error: BusinessError) => {
      });
  } catch (error) {
  }
}

export function confirmFeedback(): void {
  if (!isHapticEnabled()) {
    return;
  }
  try {
    vibrator.startVibration({ type: 'time', duration: 22 }, { id: 0, usage: 'touch' })
      .catch((error: BusinessError) => {
      });
  } catch (error) {
  }
}
