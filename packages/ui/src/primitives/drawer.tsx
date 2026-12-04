import { Modal, type DialogProps } from "./dialog";

export function Drawer({ side = "right", ...props }: DialogProps & { side?: "left" | "right" }) {
  return <Modal {...props} placement={side} />;
}
