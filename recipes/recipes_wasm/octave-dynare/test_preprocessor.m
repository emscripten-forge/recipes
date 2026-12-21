dynare_root = fullfile(OCTAVE_HOME, 'lib', 'dynare');
addpath(fullfile(dynare_root, 'mex', 'octave'));
assert(exist('dynare_preprocessor', 'file'), 3);

mod = 'collard_2001_theoretical_moments';

status = dynare_preprocessor([mod '.mod']);
assert(status, 0);
assert(isfile(fullfile(['+' mod], 'driver.m')));
assert(isfile(fullfile(['+' mod], 'dynamic_resid.m')));

% Second run in the same session
delete(fullfile(['+' mod], 'driver.m'));
status = dynare_preprocessor([mod '.mod'], 'nopreprocessoroutput');
assert(status, 0);
assert(isfile(fullfile(['+' mod], 'driver.m')));

% A preprocessor error must return a status, not end Octave
fid = fopen('bad_model.mod', 'w');
fprintf(fid, 'var x;\nmodel;\nx = ;\nend;\n');
fclose(fid);
status = dynare_preprocessor('bad_model.mod');
assert(status != 0);

status = dynare_preprocessor('no_such_file.mod');
assert(status != 0);

% Output can be captured with evalc, as dynare.m does
out = evalc('status = dynare_preprocessor([mod ''.mod'']);');
assert(status, 0);
assert(! isempty(strfind(out, 'Preprocessing completed.')));

disp('dynare_preprocessor: all checks passed');
