function dummy_cache_algorithm
% MATLAB 占位算法，用于模拟 MATLAB 命令行调用接口。
inputText = fileread('input.json');
inputData = jsondecode(inputText);

hit = rand() > 0.45;
utility = 10 + rand() * 5 + double(hit) * 3;
delay = double(hit) * 80 + double(~hit) * 220 + rand() * 20;
alg_time = 2 + rand() * 6;

outputData = struct();
outputData.hit = hit;
outputData.utility = utility;
outputData.delay = delay;
outputData.alg_time = alg_time;
outputData.cache_list = {{inputData.tile_id}};

jsonText = jsonencode(outputData);
fid = fopen('output.json', 'w');
fprintf(fid, '%s', jsonText);
fclose(fid);
end
