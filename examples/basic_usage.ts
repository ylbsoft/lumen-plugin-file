/**
 * file 插件前端调用示例
 * 
 * 展示如何在 Vue3 + TypeScript + Tauri 环境中调用后端插件
 */

import { invoke } from '@tauri-apps/api/core';
import { listen, emit } from '@tauri-apps/api/event';

// 插件接口类型定义
interface PluginResponse {
    success: boolean;
    data?: any;
    message?: string;
    duration: number;
}

interface PluginEvent {
    name: string;
    data: any;
    source: string;
    timestamp: number;
}

// 插件调用类
export class filePluginClient {
    private pluginName: string;

    constructor(pluginName: string = 'file') {
        this.pluginName = pluginName;
    }

    /**
     * 调用插件命令
     */
    async callCommand(command: string, params: Record<string, any> = {}): Promise<PluginResponse> {
        try {
            const result = await invoke<PluginResponse>(`${this.pluginName}:${command}`, params);
            console.log(`插件命令 ${command} 调用成功:`, result);
            return result;
        } catch (error) {
            console.error(`插件命令 ${command} 调用失败:`, error);
            throw error;
        }
    }

    /**
     * 处理文件
     */
    async processFile(filePath: string, options: Record<string, any> = {}): Promise<PluginResponse> {
        return this.callCommand('process_file', {
            file_path: filePath,
            ...options
        });
    }

    /**
     * 获取文件信息
     */
    async getFileInfo(filePath: string): Promise<PluginResponse> {
        return this.callCommand('get_file_info', {
            file_path: filePath
        });
    }

    /**
     * 订阅插件事件
     */
    async subscribeToEvents(eventHandler: (event: PluginEvent) => void): Promise<void> {
        // 订阅文件创建事件
        await listen<PluginEvent>('file.created', (event) => {
            console.log('文件创建事件:', event.payload);
            eventHandler(event.payload);
        });

        // 订阅文件更新事件
        await listen<PluginEvent>('file.updated', (event) => {
            console.log('文件更新事件:', event.payload);
            eventHandler(event.payload);
        });

        // 订阅插件状态事件
        await listen<PluginEvent>('plugin.started', (event) => {
            console.log('插件启动事件:', event.payload);
            eventHandler(event.payload);
        });

        await listen<PluginEvent>('plugin.stopped', (event) => {
            console.log('插件停止事件:', event.payload);
            eventHandler(event.payload);
        });
    }

    /**
     * 发布事件到插件
     */
    async emitEvent(eventName: string, data: any): Promise<void> {
        try {
            await emit(`${this.pluginName}:${eventName}`, data);
            console.log(`事件 ${eventName} 发布成功:`, data);
        } catch (error) {
            console.error(`事件 ${eventName} 发布失败:`, error);
            throw error;
        }
    }
}

// Vue3 组合式 API 使用示例
export function usefilePlugin() {
    const pluginClient = new filePluginClient();

    // 处理文件
    const processFile = async (filePath: string, options?: Record<string, any>) => {
        try {
            const result = await pluginClient.processFile(filePath, options);
            return result;
        } catch (error) {
            console.error('处理文件失败:', error);
            throw error;
        }
    };

    // 获取文件信息
    const getFileInfo = async (filePath: string) => {
        try {
            const result = await pluginClient.getFileInfo(filePath);
            return result;
        } catch (error) {
            console.error('获取文件信息失败:', error);
            throw error;
        }
    };

    // 订阅事件
    const subscribeToEvents = (eventHandler: (event: PluginEvent) => void) => {
        return pluginClient.subscribeToEvents(eventHandler);
    };

    // 发布事件
    const emitEvent = async (eventName: string, data: any) => {
        try {
            await pluginClient.emitEvent(eventName, data);
        } catch (error) {
            console.error('发布事件失败:', error);
            throw error;
        }
    };

    return {
        processFile,
        getFileInfo,
        subscribeToEvents,
        emitEvent
    };
}

// Vue3 组件使用示例
export default {
    name: 'filePluginExample',
    setup() {
        const { processFile, getFileInfo, subscribeToEvents, emitEvent } = usefilePlugin();

        // 处理文件上传
        const handleFileUpload = async (file: File) => {
            try {
                const result = await processFile(file.name, {
                    content: await file.text(),
                    size: file.size,
                    type: file.type
                });
                console.log('文件处理结果:', result);
            } catch (error) {
                console.error('文件处理失败:', error);
            }
        };

        // 监听插件事件
        const handlePluginEvent = (event: PluginEvent) => {
            console.log('收到插件事件:', event);
            // 根据事件类型处理
            switch (event.name) {
                case 'file.created':
                    console.log('新文件创建:', event.data);
                    break;
                case 'file.updated':
                    console.log('文件已更新:', event.data);
                    break;
                case 'plugin.started':
                    console.log('插件已启动:', event.data);
                    break;
                case 'plugin.stopped':
                    console.log('插件已停止:', event.data);
                    break;
            }
        };

        // 组件挂载时订阅事件
        onMounted(async () => {
            await subscribeToEvents(handlePluginEvent);
        });

        // 发布自定义事件
        const publishCustomEvent = async () => {
            await emitEvent('custom.event', {
                message: 'Hello from frontend!',
                timestamp: Date.now()
            });
        };

        return {
            handleFileUpload,
            handlePluginEvent,
            publishCustomEvent
        };
    }
};

// 使用示例
export const exampleUsage = {
    // 基本使用
    async basicUsage() {
        const plugin = new filePluginClient();
        
        // 调用插件命令
        const result = await plugin.callCommand('process_file', {
            file_path: '/path/to/file.txt',
            options: { encoding: 'utf-8' }
        });
        
        console.log('插件响应:', result);
    },

    // 事件监听
    async eventListening() {
        const plugin = new filePluginClient();
        
        // 订阅事件
        await plugin.subscribeToEvents((event) => {
            console.log('收到事件:', event);
        });
        
        // 发布事件
        await plugin.emitEvent('test.event', {
            message: 'Test event from frontend'
        });
    },

    // 错误处理
    async errorHandling() {
        const plugin = new filePluginClient();
        
        try {
            await plugin.callCommand('nonexistent_command');
        } catch (error) {
            console.error('命令调用失败:', error);
            // 处理错误
        }
    }
};
