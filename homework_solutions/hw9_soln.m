%%% HW 9 - CE 640

clc;
clear;

% Define variables for data files

% Call to ASCII file
pptFile = 'PRISM_ppt_30yr_normal_4kmM2_annual_asc.asc';

% Call to shapefile of state boundaries
stateShapefile = 'usastatelo.shp';

% Read state polygons using lat/long coords
states = shaperead(stateShapefile, 'UseGeoCoords', true);

% Convert states to usable format

% Count the number of states 
numStates = numel(states);

% Create column string array with all state names
stateNames = string({states.Name}).';

% Using WG84 ellipsoid for calculation, using km
ellipsoid = wgs84Ellipsoid('kilometer');

% Define column  vector to store areas
stateArea_km2 = zeros(numStates,1);

% Part 1: Get state areas

% Loop through all states and calculate total area
% Call to latitude first in all cases
for i = 1:numStates
    %Create column vectors for lat and long
    lat = states(i).Lat(:);
    lon = states(i).Lon(:);

    % Use masks to deal with islands
    % Find not a number entries
    nanMask = isnan(lat) | isnan(lon);

    % store where the polygons are disconnected
    idxBreak = find(nanMask);

    % STore beginning and end of polygons
    idxEdges = [0; idxBreak; numel(lat)+1];

    % Define variable to store areas
    totalArea = 0;
    
    % Loop through all polygons in each state and sum areas
    for k = 1:numel(idxEdges)-1
        i1 = idxEdges(k)+1;
        i2 = idxEdges(k+1)-1;
        % ensure there are enough points to find area
        if i2>i1

            % Get coords of each polygon
            latPart = lat(i1:i2);
            lonPart = lon(i1:i2);

            % calculate area in each polygon
            subArea = areaint(latPart, lonPart, ellipsoid);

            % Adds areas of disconnected polygons to total
            totalArea = totalArea + abs(subArea);
        end
    end

    % Store area from each state to previously defined column vector
    stateArea_km2(i) = totalArea;
end

% Create data table with appropriate headers
T_area = table(stateNames, stateArea_km2, ...
'VariableNames', {'State', 'Area_km2'});

% Print table to command window to ensure proper execution
disp('--- State Areas (km^2) ---');
disp(T_area);

% Write areas to csv file 
writetable(T_area, 'state_areas_km2.csv');

% Part 2: calculate mean annual precipitation

% Read PRISM ASCII grid
% Z for precipitation, R for spatial reference of lat/lon limits and
% resolution
[Z, R] = readgeoraster(pptFile, 'OutputType', 'double');

% Any values less than zero to Nan so not included
Z(Z < 0) = NaN;

% Create grid of lat/lon
% Use grid cell center for lat/lon
[LON, LAT] = meshgrid( ...
    (0:1:R.RasterSize(2)-1) * R.CellExtentInLongitude + R.LongitudeLimits(1), ...
    (R.RasterSize(1)-1:-1:0) * R.CellExtentInLatitude  + R.LatitudeLimits(1));

% Create vector to store precipitation values for eacvh state
statePrecip = nan(numStates, 1);  

% Loop through all states
for i = 1:numStates
    lat = states(i).Lat(:);
    lon = states(i).Lon(:);
    
    % create masks for polygons
    mask = false(size(Z));
    
    % Similar process for handling missijng values to area section
    nanMask  = isnan(lat) | isnan(lon);
    idxBreak = find(nanMask);
    idxEdges = [0; idxBreak; numel(lat)+1];

    % Similar loop through each state as areas
    for k = 1:numel(idxEdges)-1
        i1 = idxEdges(k)+1;
        i2 = idxEdges(k+1)-1;
        if i2 > i1
            latPart = lat(i1:i2);
            lonPart = lon(i1:i2);

            % Identify grid points in each polygon
            [in, on] = inpolygon(LON, LAT, lonPart, latPart);
            % Pipe islands into single polygon
            mask = mask | in | on;
        end
    end
    
    % With loop, store precipitation values from mask variable
    vals = Z(mask);

    % Average precipitation from each state, don't use nan values in
    % average
    statePrecip(i) = mean(vals, 'omitnan');
end

% Same process for storing data and displaying as in area
T_precip = table(stateNames, statePrecip, ...
    'VariableNames', {'State', 'MeanAnnualPrecip'});

disp('--- State Mean Annual Precipitation (PRISM units, typically mm/year) ---');
disp(T_precip);

writetable(T_precip, 'state_precip_mm.csv');