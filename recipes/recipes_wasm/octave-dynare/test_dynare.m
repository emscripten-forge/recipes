pkg rebuild -global;
dynare_root = fullfile(OCTAVE_HOME, 'lib', 'dynare');
addpath(fullfile(dynare_root, 'matlab'));
mex_fallbacks = dir(fullfile(dynare_root, 'matlab', 'missing', 'mex'));
for i = 1:numel(mex_fallbacks)
  if mex_fallbacks(i).isdir && mex_fallbacks(i).name(1) != '.' && ! strcmp(mex_fallbacks(i).name, 'mjdgges')
    addpath(fullfile(dynare_root, 'matlab', 'missing', 'mex', mex_fallbacks(i).name));
  end
end

dynare collard_2001_theoretical_moments nograph

global oo_ M_
assert(exist('mjdgges') == 3);
assert(isfield(oo_, 'dr'));
assert(isfield(oo_, 'irfs'));
disp(oo_.var(1:3, 1:3));
disp('dynare: stoch_simul finished');
