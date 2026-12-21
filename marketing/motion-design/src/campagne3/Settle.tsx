/**
 * Au rendu, retient la capture de chaque image jusqu'à ce que le navigateur ait
 * eu trois tours pour peindre (sécurité, en plus du décor sur un seul calque : voir
 * `Plane` dans `World.tsx`).
 */
import { useLayoutEffect } from 'react';
import { continueRender, delayRender, getRemotionEnvironment, useCurrentFrame } from 'remotion';

export const Settle: React.FC = () => {
  const frame = useCurrentFrame();
  useLayoutEffect(() => {
    if (!getRemotionEnvironment().isRendering) return;
    const handle = delayRender(`Peinture de l'image ${frame}`);
    let done = false;
    const finish = (): void => {
      if (!done) continueRender(handle);
      done = true;
    };
    requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(finish)));
    return finish;
  }, [frame]);
  return null;
};
