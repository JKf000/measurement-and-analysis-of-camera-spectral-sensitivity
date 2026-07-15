%自定义自动排序函数
function sortedNames = sort_nat(names)
    % 排序文件夹名称（根据数字顺序）
    [~, sortedIndices] = sort(cellfun(@(x) str2double(x), names), 'ascend');
    sortedNames = names(sortedIndices);
end
