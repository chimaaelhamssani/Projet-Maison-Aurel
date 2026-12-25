BEGIN;

UPDATE public.hotel
SET hero_video_url = '/media/hero.mp4',
    hero_poster_url = '/images/v4/hero-attached-eiffel.png'
WHERE hero_video_url IS DISTINCT FROM '/media/hero.mp4'
   OR hero_poster_url IS DISTINCT FROM '/images/v4/hero-attached-eiffel.png';

COMMIT;
