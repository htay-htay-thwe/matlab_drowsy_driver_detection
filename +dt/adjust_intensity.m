function J = adjust_intensity(I, alpha, beta, gamma)
% J = alpha * I.^gamma + beta, clipped to [0,1]
J = alpha * (I.^gamma) + beta;
J = min(max(J,0),1);
end
