function str = bool2str(value)
    if value
        str = '通过';
    else
        str = '失败';
    end
end

%% 辅助函数：显示 MWC 算法详细结果
