import { curves } from '@kit.ArkUI';

let reduceMotionValue: boolean = false;
let hapticValue: boolean = true;

export function setReduceMotion(value: boolean): void {
  reduceMotionValue = value === true;
}

export function isReduceMotion(): boolean {
  return reduceMotionValue;
}

export function setHapticEnabled(value: boolean): void {
  hapticValue = value !== false;
}

export function isHapticEnabled(): boolean {
  return hapticValue;
}

export function motionDuration(ms: number): number {
  if (reduceMotionValue) {
    return 0;
  }
  return ms;
}

export function motionCurveFor(settle: number = 32): ICurve {
  if (reduceMotionValue) {
    return curves.cubicBezierCurve(0.2, 0, 0.8, 1);
  }
  return curves.springCurve(0, 1, 300, settle);
}

export function fadeTransitionFor(duration: number): TransitionEffect {
  const ms = motionDuration(duration);
  return TransitionEffect.OPACITY.animation({ duration: ms, curve: Curve.FastOutSlowIn });
}
