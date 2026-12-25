import { uiMaterial } from '@kit.ArkUI';

export const IMMERSIVE_STYLE_NAMES: string[] = [
  'ULTRA_THIN',
  'THIN',
  'REGULAR',
  'THICK',
  'ULTRA_THICK',
];

export function immersiveStyleLabel(index: number): string {
  if (index === 0) {
    return '超薄';
  }
  if (index === 1) {
    return '薄';
  }
  if (index === 2) {
    return '标准';
  }
  if (index === 3) {
    return '厚';
  }
  return '超厚';
}

export function immersiveStyleOf(level: number): uiMaterial.ImmersiveStyle {
  const index = Math.min(IMMERSIVE_STYLE_NAMES.length - 1, Math.max(0, Math.round(level)));
  if (index === 0) {
    return uiMaterial.ImmersiveStyle.ULTRA_THIN;
  }
  if (index === 1) {
    return uiMaterial.ImmersiveStyle.THIN;
  }
  if (index === 3) {
    return uiMaterial.ImmersiveStyle.THICK;
  }
  if (index === 4) {
    return uiMaterial.ImmersiveStyle.ULTRA_THICK;
  }
  return uiMaterial.ImmersiveStyle.REGULAR;
}

export function immersiveMaterial(level: number, interactive: boolean, lightFeedback: boolean): uiMaterial.ImmersiveMaterial {
  if (lightFeedback) {
    return new uiMaterial.ImmersiveMaterial({
      style: immersiveStyleOf(level),
      interactive: interactive,
      lightEffect: {},
    });
  }
  return new uiMaterial.ImmersiveMaterial({
    style: immersiveStyleOf(level),
    interactive: interactive,
  });
}

export function immersiveSupported(): boolean {
  return uiMaterial.isImmersiveMaterialSupported();
}

export function immersiveComputeLevel(): number {
  const level = uiMaterial.getGlobalMaterialLevel();
  if (level === uiMaterial.MaterialLevel.EXQUISITE) {
    return 0;
  }
  if (level === uiMaterial.MaterialLevel.GENTLE) {
    return 1;
  }
  return 2;
}
