// Tailwind CSS 配置
tailwind.config = {
    theme: {
        extend: {
            colors: {
                primary: '#6366F1',    // 主色调：靛蓝色（现代感）
                secondary: '#10B981',  // 辅助色：翠绿色（活力）
                accent: '#F59E0B',     // 强调色：琥珀色
                neutral: '#F8FAFC',    // 中性色：更柔和的背景
                danger: '#EF4444',     // 危险色：现代红
                success: '#10B981',     // 成功色：翠绿
                warning: '#F59E0B',    // 警告色：琥珀
                purple: {
                    50: '#F5F3FF',
                    100: '#EDE9FE',
                    500: '#8B5CF6',
                    600: '#7C3AED',
                },
                gray: {
                    50: '#F9FAFB',
                    100: '#F3F4F6',
                    200: '#E5E7EB',
                    300: '#D1D5DB',
                    400: '#9CA3AF',
                    500: '#6B7280',
                    600: '#4B5563',
                    700: '#374151',
                    800: '#1F2937',
                    900: '#111827',
                }
            },
            fontFamily: {
                inter: ['Inter', 'system-ui', 'sans-serif'],
            },
            animation: {
                'fade-in': 'fadeIn 0.5s ease-in-out',
                'slide-up': 'slideUp 0.5s ease-out',
                'scale-in': 'scaleIn 0.3s ease-out',
                'pulse-slow': 'pulse 3s cubic-bezier(0.4, 0, 0.6, 1) infinite',
                'float': 'float 6s ease-in-out infinite',
            },
            keyframes: {
                fadeIn: {
                    '0%': { opacity: '0' },
                    '100%': { opacity: '1' },
                },
                slideUp: {
                    '0%': { transform: 'translateY(20px)', opacity: '0' },
                    '100%': { transform: 'translateY(0)', opacity: '1' },
                },
                scaleIn: {
                    '0%': { transform: 'scale(0.95)', opacity: '0' },
                    '100%': { transform: 'scale(1)', opacity: '1' },
                },
                float: {
                    '0%, 100%': { transform: 'translateY(0px)' },
                    '50%': { transform: 'translateY(-20px)' },
                },
            },
        },
    }
}

