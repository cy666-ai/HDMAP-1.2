function is_closed = verify_closure(B_final, dependency_matrix)
    % 验证集合是否为闭合子图

    is_closed = true;

    for i = B_final
        successors = find(dependency_matrix(i, :));
        for j = successors
            if ~ismember(j, B_final)
                is_closed = false;
                return;
            end
        end
    end
end