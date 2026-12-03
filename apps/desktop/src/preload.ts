import { contextBridge, ipcRenderer } from "electron";

interface DesktopHostInfo {
  readonly origin: string;
  readonly platform: NodeJS.Platform;
  readonly arch: string;
  readonly appVersion: string;
}

contextBridge.exposeInMainWorld("medsuiteDesktop", {
  isDesktopHost: true,
  platform: process.platform,
  getHostInfo: (): Promise<DesktopHostInfo> => ipcRenderer.invoke("medsuite:get-host-info"),
});
