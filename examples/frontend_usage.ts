//! # File 插件前端使用示例
//!
//! 这个文件展示了如何在前端（Vue3 + TypeScript + Tauri）中使用 File 插件。
//! 包括通过 Tauri invoke 调用插件命令，以及通过事件总线监听插件事件。

import { invoke } from "@tauri-apps/api/core";
import { listen, emit } from "@tauri-apps/api/event";

// ============================================================================
// 类型定义
// ============================================================================

/**
 * 文件节点结构
 * 对应后端的 FileNodeCore 结构
 */
export interface FileNode {
  name: string;
  path: string;
  isDirectory: boolean;
  childrenLoaded: boolean;
  children?: FileNode[];
  size?: number;
  modifiedAt?: number;
  createdAt?: number;
  extension?: string;
  isHidden?: boolean;
  isReadonly?: boolean;
}

/**
 * 命令结果结构
 */
export interface CommandResult<T = any> {
  success: boolean;
  data?: T;
  error?: string;
  duration: number;
}

/**
 * 文件插件命令参数
 */
export interface DirInfoParams {
  path: string;
}

export interface GetFileInfoParams {
  path: string;
}

export interface ProcessFileParams {
  file_path: string;
}

// ============================================================================
// File 插件客户端类
// ============================================================================

/**
 * File 插件客户端
 * 提供类型安全的方法来调用 File 插件的各种功能
 */
export class FilePluginClient {
  private pluginName = "file";

  /**
   * 获取目录信息（包含子节点）
   * 这是从 Lumen 核心迁移过来的 dir_info 功能
   *
   * @param path 目录路径
   * @returns 目录的完整信息，包括所有子节点
   */
  async getDirInfo(path: string): Promise<CommandResult<FileNode>> {
    try {
      const result = await invoke<CommandResult<FileNode>>(
        `${this.pluginName}:dir_info`,
        {
          path: path,
        } as DirInfoParams
      );
      return result;
    } catch (error) {
      return {
        success: false,
        data: undefined,
        error: `调用 dir_info 失败: ${error}`,
        duration: 0,
      };
    }
  }

  /**
   * 获取文件信息（不包含子节点）
   *
   * @param path 文件或目录路径
   * @returns 文件的基本信息
   */
  async getFileInfo(path: string): Promise<CommandResult<FileNode>> {
    try {
      const result = await invoke<CommandResult<FileNode>>(
        `${this.pluginName}:get_file_info`,
        {
          path: path,
        } as GetFileInfoParams
      );
      return result;
    } catch (error) {
      return {
        success: false,
        data: undefined,
        error: `调用 get_file_info 失败: ${error}`,
        duration: 0,
      };
    }
  }

  /**
   * 处理文件
   *
   * @param filePath 文件路径
   * @returns 处理结果
   */
  async processFile(filePath: string): Promise<CommandResult<any>> {
    try {
      const result = await invoke<CommandResult<any>>(
        `${this.pluginName}:process_file`,
        {
          file_path: filePath,
        } as ProcessFileParams
      );
      return result;
    } catch (error) {
      return {
        success: false,
        data: undefined,
        error: `调用 process_file 失败: ${error}`,
        duration: 0,
      };
    }
  }

  /**
   * 监听文件相关事件
   *
   * @param onFileCreated 文件创建事件回调
   * @param onFileModified 文件修改事件回调
   * @param onFileDeleted 文件删除事件回调
   * @returns 取消监听的函数
   */
  async listenToFileEvents(
    onFileCreated?: (data: any) => void,
    onFileModified?: (data: any) => void,
    onFileDeleted?: (data: any) => void
  ): Promise<() => void> {
    const unlisteners: (() => void)[] = [];

    // 监听文件创建事件
    if (onFileCreated) {
      const unlistenCreated = await listen("file.created", (event) => {
        console.log("文件创建事件:", event.payload);
        onFileCreated(event.payload);
      });
      unlisteners.push(unlistenCreated);
    }

    // 监听文件修改事件
    if (onFileModified) {
      const unlistenModified = await listen("file.modified", (event) => {
        console.log("文件修改事件:", event.payload);
        onFileModified(event.payload);
      });
      unlisteners.push(unlistenModified);
    }

    // 监听文件删除事件
    if (onFileDeleted) {
      const unlistenDeleted = await listen("file.deleted", (event) => {
        console.log("文件删除事件:", event.payload);
        onFileDeleted(event.payload);
      });
      unlisteners.push(unlistenDeleted);
    }

    // 返回取消监听的函数
    return () => {
      unlisteners.forEach((unlisten) => unlisten());
    };
  }
}

// ============================================================================
// Vue3 Composition API 示例
// ============================================================================

/**
 * Vue3 Composition API 的 File 插件 Hook
 * 提供响应式的文件操作功能
 */
export function useFilePlugin() {
  const client = new FilePluginClient();

  // 响应式状态
  const currentDir = ref<FileNode | null>(null);
  const loading = ref(false);
  const error = ref<string | null>(null);

  /**
   * 加载目录信息
   */
  const loadDirectory = async (path: string) => {
    loading.value = true;
    error.value = null;

    try {
      const result = await client.getDirInfo(path);
      if (result.success && result.data) {
        currentDir.value = result.data;
      } else {
        error.value = result.error || "加载目录失败";
      }
    } catch (err) {
      error.value = `加载目录时发生错误: ${err}`;
    } finally {
      loading.value = false;
    }
  };

  /**
   * 获取文件信息
   */
  const getFileInfo = async (path: string) => {
    loading.value = true;
    error.value = null;

    try {
      const result = await client.getFileInfo(path);
      if (result.success && result.data) {
        return result.data;
      } else {
        error.value = result.error || "获取文件信息失败";
        return null;
      }
    } catch (err) {
      error.value = `获取文件信息时发生错误: ${err}`;
      return null;
    } finally {
      loading.value = false;
    }
  };

  /**
   * 处理文件
   */
  const processFile = async (filePath: string) => {
    loading.value = true;
    error.value = null;

    try {
      const result = await client.processFile(filePath);
      if (result.success) {
        return result.data;
      } else {
        error.value = result.error || "处理文件失败";
        return null;
      }
    } catch (err) {
      error.value = `处理文件时发生错误: ${err}`;
      return null;
    } finally {
      loading.value = false;
    }
  };

  /**
   * 设置事件监听
   */
  const setupEventListeners = async () => {
    return await client.listenToFileEvents(
      (data) => {
        console.log("文件创建:", data);
        // 可以在这里更新 UI 状态
      },
      (data) => {
        console.log("文件修改:", data);
        // 可以在这里更新 UI 状态
      },
      (data) => {
        console.log("文件删除:", data);
        // 可以在这里更新 UI 状态
      }
    );
  };

  return {
    // 状态
    currentDir: readonly(currentDir),
    loading: readonly(loading),
    error: readonly(error),

    // 方法
    loadDirectory,
    getFileInfo,
    processFile,
    setupEventListeners,
  };
}

// ============================================================================
// 使用示例
// ============================================================================

/**
 * 在 Vue 组件中使用 File 插件的示例
 */
export const FilePluginExample = {
  setup() {
    const {
      currentDir,
      loading,
      error,
      loadDirectory,
      getFileInfo,
      processFile,
    } = useFilePlugin();

    // 组件挂载时加载当前目录
    onMounted(async () => {
      await loadDirectory("/tmp");
    });

    // 处理文件点击
    const handleFileClick = async (file: FileNode) => {
      if (file.isDirectory) {
        // 如果是目录，加载其内容
        await loadDirectory(file.path);
      } else {
        // 如果是文件，获取其详细信息
        const fileInfo = await getFileInfo(file.path);
        console.log("文件信息:", fileInfo);
      }
    };

    // 处理文件处理
    const handleProcessFile = async (file: FileNode) => {
      if (!file.isDirectory) {
        const result = await processFile(file.path);
        console.log("文件处理结果:", result);
      }
    };

    return {
      currentDir,
      loading,
      error,
      handleFileClick,
      handleProcessFile,
    };
  },
};

// ============================================================================
// 直接使用示例（非 Vue）
// ============================================================================

/**
 * 直接使用 File 插件客户端的示例
 */
export async function directUsageExample() {
  const client = new FilePluginClient();

  try {
    // 获取目录信息
    console.log("获取 /tmp 目录信息...");
    const dirResult = await client.getDirInfo("/tmp");
    if (dirResult.success) {
      console.log("目录信息:", dirResult.data);
    } else {
      console.error("获取目录信息失败:", dirResult.error);
    }

    // 获取特定文件信息
    console.log("获取特定文件信息...");
    const fileResult = await client.getFileInfo("/tmp/test.txt");
    if (fileResult.success) {
      console.log("文件信息:", fileResult.data);
    } else {
      console.error("获取文件信息失败:", fileResult.error);
    }

    // 处理文件
    console.log("处理文件...");
    const processResult = await client.processFile("/tmp/test.txt");
    if (processResult.success) {
      console.log("文件处理结果:", processResult.data);
    } else {
      console.error("文件处理失败:", processResult.error);
    }

    // 设置事件监听
    console.log("设置事件监听...");
    const unlisten = await client.listenToFileEvents(
      (data) => console.log("文件创建事件:", data),
      (data) => console.log("文件修改事件:", data),
      (data) => console.log("文件删除事件:", data)
    );

    // 5秒后取消监听
    setTimeout(() => {
      unlisten();
      console.log("事件监听已取消");
    }, 5000);
  } catch (error) {
    console.error("使用 File 插件时发生错误:", error);
  }
}

// 导出默认的客户端实例
export const filePlugin = new FilePluginClient();
