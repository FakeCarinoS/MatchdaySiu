import { uiMaterial } from '@kit.ArkUI';
import { tr } from './I18n';

export const IMMERSIVE_STYLE_NAMES: string[] = [
  'ULTRA_THIN',
  'THIN',
  'REGULAR',
  'THICK',
  'ULTRA_THICK',
];

export function immersiveStyleLabel(index: number): string {
  if (index === 0) {
    return tr('material_ultra_thin', '超薄', 'Ultra thin');
  }
  if (index === 1) {
    return tr('material_thin', '薄', 'Thin');
  }
  if (index === 2) {
    return tr('material_standard', '标准', 'Standard');
  }
  if (index === 3) {
    return tr('material_thick', '厚', 'Thick');
  }
  return tr('material_ultra_thick', '超厚', 'Ultra thick');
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
