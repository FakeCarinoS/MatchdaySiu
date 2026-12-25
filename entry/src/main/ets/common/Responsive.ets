export const LAYOUT_COMPACT: string = 'compact';
export const LAYOUT_MEDIUM: string = 'medium';
export const LAYOUT_EXPANDED: string = 'expanded';

export const CONTENT_MAX: number = 1280;
export const READ_MAX: number = 900;
export const PITCH_MAX: number = 560;

export function layoutOf(widthVp: number): string {
  if (widthVp >= 1000) {
    return LAYOUT_EXPANDED;
  }
  if (widthVp >= 600) {
    return LAYOUT_MEDIUM;
  }
  return LAYOUT_COMPACT;
}

export function isRail(layout: string): boolean {
  return layout !== LAYOUT_COMPACT;
}

export function isExpanded(layout: string): boolean {
  return layout === LAYOUT_EXPANDED;
}

export function pageColumns(layout: string): number {
  return layout === LAYOUT_EXPANDED ? 2 : 1;
}

export function contentWidth(layout: string): string {
  if (layout === LAYOUT_EXPANDED) {
    return '100%';
  }
  return '100%';
}

export function railWidth(layout: string): number {
  return layout === LAYOUT_EXPANDED ? 196 : 76;
}

export function scrollBarState(layout: string): BarState {
  return layout === LAYOUT_COMPACT ? BarState.Off : BarState.Auto;
}
