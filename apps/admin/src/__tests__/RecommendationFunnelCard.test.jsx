import React from 'react';
import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import RecommendationFunnelCard from '../components/RecommendationFunnelCard';

describe('RecommendationFunnelCard', () => {
  it('renders impression -> tap -> booking counts and rates', () => {
    render(
      <RecommendationFunnelCard
        funnel={{ impressions: 200, taps: 50, bookings: 15 }}
      />
    );

    expect(screen.getByTestId('recommendation-funnel-card')).toBeTruthy();
    expect(screen.getByText('200')).toBeTruthy();
    expect(screen.getByText('50')).toBeTruthy();
    expect(screen.getByText('15')).toBeTruthy();
    expect(screen.getByText('CTR 25.0%')).toBeTruthy();
    expect(screen.getByText('Book 30.0%')).toBeTruthy();
  });

  it('handles empty funnel safely without NaN', () => {
    render(<RecommendationFunnelCard funnel={{}} />);
    expect(screen.getByText('CTR 0.0%')).toBeTruthy();
    expect(screen.getByText('Book 0.0%')).toBeTruthy();
  });
});
